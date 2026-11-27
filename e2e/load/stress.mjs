// 100-concurrent-user stress run against the local Firebase emulators.
// Usage: node stress.mjs   (env: USERS=100 GROUP_SIZE=8 EXPENSES_PER_USER=3 OUT=../results/load-results.json)
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname } from 'node:path';
import {
  Metrics, startLagMonitor, makeClient, closeClient, markEmailVerified, clearEmulators, signUp, ensureProfile,
  claimUsername, sendFriendRequest, acceptFriendRequest, incomingRequests, createGroup, createExpense,
  recordSettlement, equalShares, q, onSnapshot, sleep, fb,
} from './lib.mjs';

const N = Number(process.env.USERS ?? 100);
const GROUP_SIZE = Number(process.env.GROUP_SIZE ?? 8);
const EXP_PER_USER = Number(process.env.EXPENSES_PER_USER ?? 3);
const OUT = process.env.OUT ?? '../results/load-results.json';
const run = Math.random().toString(36).slice(2, 7);
const m = new Metrics();
const stopLag = startLagMonitor();
const log = (...a) => console.log(new Date().toISOString().slice(11, 19), ...a);
const phases = [];
const phase = async (name, fn) => {
  const t0 = performance.now();
  log(`▶ ${name}`);
  const failedBefore = [...m.ops.values()].reduce((a, o) => a + o.fail, 0);
  await fn();
  const failedAfter = [...m.ops.values()].reduce((a, o) => a + o.fail, 0);
  phases.push({ name, wallMs: performance.now() - t0, failures: failedAfter - failedBefore });
  log(`✔ ${name} ${(performance.now() - t0).toFixed(0)}ms (failures: ${failedAfter - failedBefore})`);
};
const settle = (p) => p.catch(() => {}); // failures are recorded in metrics; the run continues
const each = (arr, fn) => Promise.all(arr.map((x, i) => settle(fn(x, i))));

if (!process.env.NO_CLEAR) await clearEmulators();
const users = Array.from({ length: N }, (_, i) => ({
  i, name: `Load User ${i}`, email: `load${i}.${run}@example.com`, password: 'Passw0rdLoad', username: `lu${i}_${run}`,
}));

// ------------------------------------------------------------- Phase 1: onboarding, 100 at once
await phase('1. onboarding (signup → verify → profile → username) x all users concurrently', async () => {
  await each(users, async (u) => {
    u.c = makeClient(`u${u.i}`);
    const user = await m.time('signup', () => signUp(u.c, u));
    u.uid = user.uid;
    await m.time('verify_email', () => markEmailVerified(u.uid));
    await m.time('profile_create', async () => { await u.c.auth.currentUser.getIdToken(true); await fb.reload(u.c.auth.currentUser); await ensureProfile(u.c, u.c.auth.currentUser); });
    await m.time('claim_username', () => claimUsername(u.c, u.username));
    u.ready = true;
  });
});
const live = users.filter((u) => u.ready);
log(`onboarded ${live.length}/${N}`);

// ------------------------------------------------------------- Phase 2: live listeners (what the Home screen holds open)
const listeners = [];
const seen = new Map(); // expenseId -> {t0, byUser: Map}
const propagation = [];
const listenerErrors = [];
const attach = (u, name, query, onDocs) => new Promise((resolve) => {
  const t0 = performance.now();
  let first = true;
  const unsub = onSnapshot(query, { includeMetadataChanges: false }, (snap) => {
    if (first) { first = false; m.record(`listener_first_${name}`, performance.now() - t0, true); resolve(); }
    onDocs?.(snap);
  }, (err) => {
    listenerErrors.push({ uid: u.uid, user: u.i, listener: name, code: err.code });
    m.record(`listener_first_${name}`, performance.now() - t0, false, err.code);
    if (first) { first = false; resolve(); }
  });
  listeners.push(unsub);
});

await phase('2. open live listeners for every user (expenses, friends, groups, settlements, notifications)', async () => {
  await each(live, async (u) => {
    await Promise.all([
      attach(u, 'my_expenses', q.myExpenses(u.c, u.uid), (snap) => {
        const now = performance.now();
        for (const ch of snap.docChanges()) {
          if (ch.type !== 'added' || ch.doc.metadata.hasPendingWrites) continue;
          const rec = seen.get(ch.doc.id);
          if (rec && !rec.byUser.has(u.uid) && ch.doc.data().createdBy !== u.uid) {
            rec.byUser.set(u.uid, now - rec.t0);
            propagation.push(now - rec.t0);
            m.record('propagation_expense_to_other_user', now - rec.t0, true);
          }
        }
      }),
      attach(u, 'friends', q.friends(u.c, u.uid)),
      attach(u, 'groups', q.groups(u.c, u.uid)),
      attach(u, 'settlements', q.settlements(u.c, u.uid)),
      attach(u, 'notifications', q.notifications(u.c, u.uid)),
    ]);
  });
});

// ------------------------------------------------------------- Phase 3: social graph
await phase('3. friend graph: every user sends 2 requests, then accepts what they received (all concurrent)', async () => {
  await each(live, async (u) => {
    // ring neighbours + (for group creators) every other member of their group: the rules only let a creator
    // add members who are friends of the creator, so the fixture must contain those friendships.
    const targets = [1, 2].map((off) => live[(u.i + off) % live.length]);
    if (u.i % GROUP_SIZE === 0) for (let k = 1; k < GROUP_SIZE; k++) if (live[u.i + k]) targets.push(live[u.i + k]);
    for (const peer of new Set(targets)) {
      if (peer && peer !== u) await m.time('friend_request', () => sendFriendRequest(u.c, { senderUid: u.uid, recipientUid: peer.uid, senderName: u.name, senderEmail: u.email }));
    }
  });
  await sleep(300);
  await each(live, async (u) => {
    const reqs = await m.time('friend_requests_inbox_query', () => incomingRequests(u.c, u.uid));
    for (const d of reqs.docs) {
      await m.time('friend_accept', () => acceptFriendRequest(u.c, { requestDocId: d.id, acceptorUid: u.uid, senderUid: d.data().ownerUid, acceptorName: u.name }));
    }
  });
});

// ------------------------------------------------------------- Phase 4: groups
const groups = [];
await phase(`4. create ${Math.ceil(live.length / GROUP_SIZE)} groups of ${GROUP_SIZE} (concurrent)`, async () => {
  const chunks = [];
  for (let i = 0; i < live.length; i += GROUP_SIZE) chunks.push(live.slice(i, i + GROUP_SIZE));
  await each(chunks, async (members, gi) => {
    const info = Object.fromEntries(members.map((u) => [u.uid, { name: u.name, email: u.email }]));
    const id = await m.time('group_create', () => createGroup(members[0].c, { name: `Group ${gi}`, createdBy: members[0].uid, members: info }));
    groups.push({ id, name: `Group ${gi}`, members });
  });
});

// ------------------------------------------------------------- Phase 5: whole-app journey, everyone at once
await phase(`5. full app journey: ${EXP_PER_USER} expenses per user (equal / subset / multi-payer) with notification fan-out, concurrently`, async () => {
  await each(groups.flatMap((g) => g.members.map((u, mi) => ({ g, u, mi }))), async ({ g, u, mi }) => {
    for (let k = 0; k < EXP_PER_USER; k++) {
      const kind = k % 3; // 0 = whole group equal, 1 = pair subset, 2 = two payers
      let participantsU, payers, amount = 90 + u.i;
      if (kind === 0) { participantsU = g.members; payers = [{ uid: u.uid, name: u.name, amount }]; }
      else if (kind === 1) { participantsU = [u, g.members[(mi + 1) % g.members.length]]; payers = [{ uid: u.uid, name: u.name, amount }]; }
      else {
        const other = g.members[(mi + 2) % g.members.length];
        participantsU = [u, other, g.members[(mi + 3) % g.members.length]];
        payers = [{ uid: u.uid, name: u.name, amount: amount / 2 }, { uid: other.uid, name: other.name, amount: amount / 2 }];
      }
      const shares = equalShares(amount, participantsU.map((x) => x.uid));
      const id = (await import('node:crypto')).randomUUID().replace(/-/g, '').slice(0, 20);
      seen.set(id, { t0: performance.now(), byUser: new Map() });
      await m.time('expense_create_with_notifications', () => createExpense(u.c, {
        groupId: g.id, groupName: g.name, description: `Dinner ${u.i}-${k}`, amount, payers,
        participants: participantsU.map((x, j) => ({ uid: x.uid, name: x.name, share: shares[j] })), createdBy: u.uid,
      }, { presetId: id }));
      await sleep(Math.random() * 200); // human think time
    }
  });
});

// ------------------------------------------------------------- Phase 6: settle up
await phase('6. settle up: every user records a payment to a friend (concurrent)', async () => {
  await each(live, async (u) => {
    const peer = live[(u.i + 1) % live.length];
    await m.time('settlement_create', () => recordSettlement(u.c, { fromUid: u.uid, fromName: u.name, toUid: peer.uid, toName: peer.name, amount: 12.5 }));
  });
});

// ------------------------------------------------------------- Phase 7: group-screen reads (the screen every member opens)
const groupScreenErrors = [];
await phase('7. open group details screen for every member (group expenses + group settlements query)', async () => {
  await each(groups.flatMap((g) => g.members.map((u) => ({ g, u }))), async ({ g, u }) => {
    try {
      await m.time('group_screen_expenses_query', () => fb.getDocs(q.groupExpenses(u.c, g.id)));
    } catch (e) { groupScreenErrors.push({ user: u.i, group: g.name, code: e.code }); }
  });
});

await sleep(1500); // let propagation settle
const lag = stopLag();
listeners.forEach((u) => u());
const summary = m.summary();
const totalOps = Object.values(summary).reduce((a, s) => a + s.ok + s.failed, 0);
const totalFail = Object.values(summary).reduce((a, s) => a + s.failed, 0);
const result = {
  generatedAt: new Date().toISOString(), config: { users: N, onboarded: live.length, groupSize: GROUP_SIZE, expensesPerUser: EXP_PER_USER, runId: run },
  environment: { backend: 'Firebase Auth + Firestore emulators (demo-e2e), rules = firestore.rules', client: 'Firebase JS SDK, 1 isolated client per user, single Node process' },
  phases, ops: summary, totals: { ops: totalOps, failed: totalFail },
  clientEventLoopLagMs: lag, listenerErrors, groupScreenErrors,
  errorBreakdown: Object.fromEntries(m.errors),
  propagationMs: propagation.length ? { count: propagation.length } : null,
};
mkdirSync(dirname(OUT), { recursive: true });
writeFileSync(OUT, JSON.stringify(result, null, 2));
log(`done: ${totalOps} ops, ${totalFail} failed → ${OUT}`);
for (const c of live) await closeClient(c.c);
process.exit(0);

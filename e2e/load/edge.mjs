// Edge-case / abuse / race-condition suite, executed against the real Firestore + Auth emulators with the
// project's real firestore.rules. Every case states the INTENDED behaviour; a case FAILS when the system
// behaves differently. Usage: node edge.mjs  (env OUT=../results/edge-results.json)
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname } from 'node:path';
import {
  makeClient, markEmailVerified, clearEmulators, signUp, ensureProfile, claimUsername, sendFriendRequest,
  acceptFriendRequest, createGroup, createExpense, recordSettlement, requestDocumentId, befriend, adminBatchWrite, notifRef, notifBody,
  equalShares, q, doc, collection, setDoc, getDoc, getDocs, addDoc, updateDoc, deleteDoc, query, where, limit,
  writeBatch, serverTimestamp, fb,
} from './lib.mjs';

const OUT = process.env.OUT ?? '../results/edge-results.json';
const run = Math.random().toString(36).slice(2, 7);
await clearEmulators();

let seq = 0;
async function mkUser(tag, { verify = true, username = true, profile = true } = {}) {
  const c = makeClient(tag);
  const n = seq++;
  const u = { tag, c, name: `${tag} User`, email: `${tag}.${n}.${run}@example.com`.toLowerCase(), password: 'Passw0rdEdge' };
  const user = await signUp(c, u);
  u.uid = user.uid;
  if (verify) { await markEmailVerified(u.uid); await user.getIdToken(true); await fb.reload(user); }
  if (profile) await ensureProfile(c, c.auth.currentUser);
  if (profile && verify && username) await claimUsername(c, `${tag}_${n}_${run}`.slice(0, 20));
  return u;
}
const code = (e) => e?.code ?? e?.message ?? String(e);
const attempt = async (fn) => { try { const r = await fn(); return { allowed: true, value: r }; } catch (e) { return { allowed: false, code: code(e) }; } };
const mkExpense = (u, over = {}) => {
  const base = { groupId: null, groupName: 'Friends', description: 'Edge', amount: 100, createdBy: u.uid,
    payers: [{ uid: u.uid, name: u.name, amount: 100 }], participants: [{ uid: u.uid, name: u.name, share: 100 }] };
  return { ...base, ...over };
};
const rawExpense = (u, over = {}) => {
  const p = mkExpense(u, over);
  const memberIds = over.memberIds ?? [...new Set([...p.payers.map((x) => x.uid), ...p.participants.map((x) => x.uid)])];
  return { groupId: p.groupId, groupName: p.groupName, description: p.description, category: 'Food', amount: p.amount, splitType: 'equal',
    payers: p.payers, participants: p.participants, memberIds, createdBy: over.createdBy ?? u.uid, createdAt: serverTimestamp(), updatedAt: serverTimestamp(), deleted: false };
};

const A = await mkUser('alice'), B = await mkUser('bob'), C = await mkUser('carol'), D = await mkUser('dave'), X = await mkUser('mallory');
await Promise.all([befriend(A, B), befriend(A, C), befriend(A, D)]);
const results = [];
const KNOWN_GAPS = {
  'EX-05': 'Security rules cannot sum a list; needs a callable/trigger that validates participant shares.',
  'EX-06': 'Security rules cannot sum a list; needs a callable/trigger that validates payer amounts.',
  'EX-07': 'Security rules cannot iterate a list; needs a callable/trigger that validates each share.',
  'EX-08': 'Rules cannot verify friendship for every participant of a free-form list; needs a callable/trigger.',
};
// intended: 'allow' | 'deny' | free text. severity applies when the case FAILS.
async function edgeCase(id, area, title, intended, severity, fn, gap) {
  const t0 = performance.now();
  let r;
  try { r = await fn(); } catch (e) { r = { pass: false, observed: `test error: ${code(e)}` }; }
  results.push({ id, area, title, intended, severity: r.pass ? null : severity, status: r.pass ? 'pass' : 'fail', observed: r.observed, note: r.note ?? null, knownGap: !r.pass ? (gap ?? KNOWN_GAPS[id] ?? null) : null, ms: Math.round(performance.now() - t0) });
  console.log(`${r.pass ? 'PASS' : 'FAIL'} ${id} ${title} → ${r.observed}`);
}
const expectDeny = async (fn) => { const a = await attempt(fn); return { pass: !a.allowed && a.code === 'permission-denied', observed: a.allowed ? 'ALLOWED by rules' : `denied (${a.code})` }; };
const expectAllow = async (fn) => { const a = await attempt(fn); return { pass: a.allowed, observed: a.allowed ? 'allowed' : `rejected (${a.code})` }; };

// ============================================================= ONBOARDING / ACCOUNTS
await edgeCase('ON-01', 'onboarding', 'Duplicate email signup is rejected', 'deny', 'high', async () => {
  const c = makeClient('dup'); const a = await attempt(() => signUp(c, { name: 'Dup', email: A.email, password: 'Passw0rdEdge' }));
  return { pass: !a.allowed && /email-already-in-use/.test(a.code), observed: a.allowed ? 'second account created' : a.code };
});
await edgeCase('ON-02', 'onboarding', 'Same email with different case is treated as the same account', 'deny', 'medium', async () => {
  const c = makeClient('dupcase'); const a = await attempt(() => signUp(c, { name: 'Dup', email: A.email.toUpperCase(), password: 'Passw0rdEdge' }));
  return { pass: !a.allowed, observed: a.allowed ? 'second account created' : a.code };
});
await edgeCase('ON-03', 'onboarding', '100 users race for ONE username → exactly one wins', 'exactly 1 winner', 'high', async () => {
  const racers = await Promise.all(Array.from({ length: 100 }, (_, i) => mkUser(`racer${i}`, { username: false }).catch(() => null)));
  const ok = racers.filter(Boolean);
  const outcomes = await Promise.all(ok.map((u) => attempt(() => claimUsername(u.c, `contested_${run}`))));
  const winners = outcomes.filter((o) => o.allowed).length;
  const snap = await getDoc(doc(A.c.db, 'usernames', `contested_${run}`));
  return { pass: winners === 1 && snap.exists(), observed: `${winners} winner(s) out of ${ok.length} concurrent claims; owner=${snap.data()?.uid === ok.find((_, i) => outcomes[i].allowed)?.uid ? 'winner' : 'MISMATCH'}` };
});
for (const [i, bad] of [['ON-04a', 'ABC_upper'], ['ON-04b', 'ab'], ['ON-04c', 'a'.repeat(21)], ['ON-04d', 'has space'], ['ON-04e', 'ünïcode'], ['ON-04g', 'emoji😀name'], ['ON-04h', 'dot.name'], ['ON-04i', '%2e%2e%2fescape']]) {
  await edgeCase(i, 'onboarding', `Rules reject malformed username "${bad.slice(0, 24)}" even when the client check is bypassed`, 'deny', 'high', async () => {
    const u = await mkUser(`bad${seq}`, { username: false });
    return expectDeny(() => fb.runTransaction(u.c.db, async (t) => {
      t.set(doc(u.c.db, 'usernames', bad), { uid: u.uid, createdAt: serverTimestamp() });
      t.set(doc(u.c.db, 'users', u.uid), { username: bad, updatedAt: serverTimestamp() }, { merge: true });
    }));
  });
}
await edgeCase('ON-04f', 'onboarding', 'Path-traversal username "../escape" never reaches a document path', 'rejected', 'high', async () => {
  const u = await mkUser(`trav${seq}`, { username: false });
  // The SDK's path parser rejects "usernames/../escape" with invalid-argument BEFORE any request or rule runs;
  // the client also validates ^[a-z0-9_]{3,20}$ first, and the catch-all rule denies every unmatched path.
  const sdk = await attempt(() => fb.getDoc(doc(u.c.db, 'usernames/../escape')));
  const encoded = await attempt(() => setDoc(doc(u.c.db, 'usernames', '..%2fescape'), { uid: u.uid, createdAt: serverTimestamp() }));
  const stray = await attempt(() => setDoc(doc(u.c.db, 'escape', 'x'), { a: 1 }));
  const ok = !sdk.allowed && /invalid-argument/.test(sdk.code) && !encoded.allowed && !stray.allowed && stray.code === 'permission-denied';
  return { pass: ok, observed: `SDK path parser: ${sdk.code ?? 'ALLOWED'}; encoded segment: ${encoded.code ?? 'ALLOWED'}; unmatched path: ${stray.code ?? 'ALLOWED'}` };
});
await edgeCase('ON-05', 'onboarding', 'Unverified email cannot reserve a username (client check bypassed)', 'deny', 'high', async () => {
  const u = await mkUser('unverified', { verify: false, username: false });
  return expectDeny(() => fb.runTransaction(u.c.db, async (t) => {
    t.set(doc(u.c.db, 'usernames', `uv_${run}`), { uid: u.uid, createdAt: serverTimestamp() });
    t.set(doc(u.c.db, 'users', u.uid), { username: `uv_${run}`, updatedAt: serverTimestamp() }, { merge: true });
  }));
});
await edgeCase('ON-06', 'onboarding', 'A user cannot change their own email in the profile doc', 'deny', 'high', async () =>
  expectDeny(() => updateDoc(doc(A.c.db, 'users', A.uid), { email: 'hijack@example.com' })));
await edgeCase('ON-07', 'onboarding', 'A user cannot un-suspend / change their own account status', 'deny', 'high', async () =>
  expectDeny(() => updateDoc(doc(A.c.db, 'users', A.uid), { status: 'suspended' })));
await edgeCase('ON-08', 'onboarding', 'A user cannot write another user\'s profile', 'deny', 'critical', async () =>
  expectDeny(() => updateDoc(doc(A.c.db, 'users', B.uid), { displayName: 'pwned' })));
await edgeCase('ON-09', 'onboarding', 'Usernames collection cannot be enumerated', 'deny', 'medium', async () =>
  expectDeny(() => getDocs(collection(A.c.db, 'usernames'))));
await edgeCase('ON-10', 'privacy', 'Signed-in users cannot enumerate other users\' emails (bulk read of /users)', 'deny', 'medium', async () => {
  const a = await attempt(() => getDocs(query(collection(X.c.db, 'users'), limit(500))));
  return { pass: !a.allowed, observed: a.allowed ? `ALLOWED: returned ${a.value.size} profiles incl. emails (documented as accepted trade-off in firestore.rules)` : `denied (${a.code})` };
});
await edgeCase('ON-10b', 'privacy', 'Single-profile reads by uid still work (friend flows need name/e-mail of a known uid)', 'allow', 'high', async () => {
  const own = await attempt(() => getDoc(doc(A.c.db, 'users', A.uid)));
  const other = await attempt(() => getDoc(doc(A.c.db, 'users', B.uid)));
  return { pass: own.allowed && other.allowed, observed: `own: ${own.allowed ? 'ok' : own.code}; friend by uid: ${other.allowed ? 'ok' : other.code}` };
});
await edgeCase('ON-10c', 'privacy', 'Querying /users by e-mail is denied (no e-mail → account lookup from the client)', 'deny', 'medium', async () =>
  expectDeny(() => getDocs(query(collection(X.c.db, 'users'), where('email', '==', A.email)))));
await edgeCase('ON-11', 'onboarding', 'Unauthenticated client cannot read or write any collection', 'deny', 'critical', async () => {
  const c = makeClient('anon');
  const reads = await Promise.all(['users', 'expenses', 'groups', 'friendships', 'settlements', 'usernames'].map((n) => attempt(() => getDocs(collection(c.db, n)))));
  const write = await attempt(() => addDoc(collection(c.db, 'expenses'), { amount: 1 }));
  const leaked = reads.filter((r) => r.allowed).length + (write.allowed ? 1 : 0);
  return { pass: leaked === 0, observed: leaked ? `${leaked} anonymous operations allowed` : 'all anonymous operations denied' };
});

// ============================================================= FRIENDS
await edgeCase('FR-01', 'friends', 'A→B and B→A requests sent in the same instant create exactly one request', '1 doc', 'high', async () => {
  const [p, r] = [await mkUser('fr1a'), await mkUser('fr1b')];
  await Promise.all([sendFriendRequest(p.c, { senderUid: p.uid, recipientUid: r.uid }), sendFriendRequest(r.c, { senderUid: r.uid, recipientUid: p.uid })]);
  const id = requestDocumentId(p.uid, r.uid);
  const all = await getDocs(query(collection(p.c.db, 'friendships'), where('memberUids', 'array-contains', p.uid)));
  return { pass: all.size === 1 && all.docs[0].id === id, observed: `${all.size} friendship doc(s)` };
});
await edgeCase('FR-02', 'friends', 'Double-tapping "Accept" creates exactly ONE friendship for the acceptor', '1 mirror doc', 'medium', async () => {
  const [p, r] = [await mkUser('fr2a'), await mkUser('fr2b')];
  await sendFriendRequest(p.c, { senderUid: p.uid, recipientUid: r.uid });
  const rid = requestDocumentId(p.uid, r.uid);
  await Promise.all([1, 2, 3].map(() => attempt(() => acceptFriendRequest(r.c, { requestDocId: rid, acceptorUid: r.uid, senderUid: p.uid }))));
  const mine = await getDocs(query(collection(r.c.db, 'friendships'), where('ownerUid', '==', r.uid)));
  return { pass: mine.size === 1, observed: `${mine.size} friendship docs owned by acceptor after 3 simultaneous accepts` };
});
await edgeCase('FR-03', 'friends', 'Accept racing with Decline never leaves an orphan "active" mirror', 'consistent', 'medium', async () => {
  const [p, r] = [await mkUser('fr3a'), await mkUser('fr3b')];
  await sendFriendRequest(p.c, { senderUid: p.uid, recipientUid: r.uid });
  const rid = requestDocumentId(p.uid, r.uid);
  await Promise.all([attempt(() => acceptFriendRequest(r.c, { requestDocId: rid, acceptorUid: r.uid, senderUid: p.uid })), attempt(() => deleteDoc(doc(r.c.db, 'friendships', rid)))]);
  const req = await getDoc(doc(r.c.db, 'friendships', rid));
  const mine = await getDocs(query(collection(r.c.db, 'friendships'), where('ownerUid', '==', r.uid)));
  const consistent = req.exists() ? true : mine.size === 0;
  return { pass: consistent, observed: `request exists=${req.exists()}, acceptor mirrors=${mine.size}` };
});
await edgeCase('FR-04', 'friends', 'A sender cannot unilaterally flip their own request to "active" (no consent from recipient)', 'deny', 'high', async () => {
  const [p, r] = [await mkUser('fr4a'), await mkUser('fr4b')];
  await sendFriendRequest(p.c, { senderUid: p.uid, recipientUid: r.uid });
  return expectDeny(() => updateDoc(doc(p.c.db, 'friendships', requestDocumentId(p.uid, r.uid)), { status: 'active' }));
});
await edgeCase('FR-05', 'friends', 'A user cannot create an already-"active" friendship with someone who never agreed', 'deny', 'high', async () =>
  expectDeny(() => addDoc(collection(X.c.db, 'friendships'), { ownerUid: X.uid, friendUid: A.uid, friendName: 'Alice', friendEmail: A.email,
    status: 'active', memberUids: [X.uid, A.uid], createdAt: serverTimestamp() })));
await edgeCase('FR-06', 'friends', 'Third party cannot read / modify / delete someone else\'s friendship', 'deny', 'critical', async () => {
  const [p, r] = [await mkUser('fr6a'), await mkUser('fr6b')];
  await sendFriendRequest(p.c, { senderUid: p.uid, recipientUid: r.uid });
  const ref = (c) => doc(c.db, 'friendships', requestDocumentId(p.uid, r.uid));
  const res = await Promise.all([attempt(() => getDoc(ref(X.c))), attempt(() => updateDoc(ref(X.c), { status: 'active' })), attempt(() => deleteDoc(ref(X.c)))]);
  const leaks = res.filter((x) => x.allowed && !(x.value?.exists && !x.value.exists())).length;
  return { pass: leaks === 0, observed: leaks ? `${leaks} of 3 third-party operations allowed` : 'all 3 denied' };
});
await edgeCase('FR-07', 'friends', 'Unsolicited friend-request spam to a stranger is limited (100 requests from one account)', 'rate-limited / denied', 'low', async () => {
  const victim = await mkUser('fr7v'); let ok = 0;
  const spammer = await mkUser('fr7s');
  await Promise.all(Array.from({ length: 30 }, async (_, i) => { const a = await attempt(() => addDoc(collection(spammer.c.db, 'friendships'), { ownerUid: spammer.uid, friendUid: victim.uid, friendName: `s${i}`, friendEmail: `s${i}@x.com`, status: 'requested', memberUids: [spammer.uid, victim.uid], createdAt: serverTimestamp() })); if (a.allowed) ok++; }));
  return { pass: ok <= 1, observed: `${ok}/30 duplicate spam requests accepted (no uniqueness or rate limit enforced server-side)` };
});

// ============================================================= GROUPS
await edgeCase('GR-01', 'groups', 'Non-member cannot read a group or query groups by another user\'s uid', 'deny', 'critical', async () => {
  const gid = await createGroup(A.c, { name: 'Private', createdBy: A.uid, members: { [A.uid]: { name: 'A', email: A.email }, [B.uid]: { name: 'B', email: B.email } } });
  const r = await Promise.all([attempt(() => getDoc(doc(X.c.db, 'groups', gid))), attempt(() => getDocs(q.groups(X.c, A.uid)))]);
  const leaked = r.filter((x) => x.allowed).length;
  return { pass: leaked === 0, observed: leaked ? `${leaked}/2 reads allowed` : 'both denied' };
});
await edgeCase('GR-02', 'groups', 'A group cannot be created that silently adds non-friends / strangers as members', 'deny', 'medium', async () =>
  expectDeny(() => createGroup(X.c, { name: 'Spam', createdBy: X.uid, members: { [X.uid]: { name: 'm', email: X.email }, [A.uid]: { name: 'Alice', email: A.email } } })));
await edgeCase('GR-03', 'groups', 'A regular member cannot remove another member from the group', 'deny', 'medium', async () => {
  const gid = await createGroup(A.c, { name: 'Trip', createdBy: A.uid, members: { [A.uid]: { name: 'A', email: A.email }, [B.uid]: { name: 'B', email: B.email }, [C.uid]: { name: 'C', email: C.email } } });
  return expectDeny(() => updateDoc(doc(B.c.db, 'groups', gid), { memberIds: [B.uid, C.uid] })); // B kicks the creator A
});
await edgeCase('GR-04', 'groups', 'Only the creator may delete the group', 'deny', 'high', async () => {
  const gid = await createGroup(A.c, { name: 'Trip2', createdBy: A.uid, members: { [A.uid]: { name: 'A', email: A.email }, [B.uid]: { name: 'B', email: B.email } } });
  return expectDeny(() => deleteDoc(doc(B.c.db, 'groups', gid)));
});

// ============================================================= EXPENSES
const eu = await mkUser('eexp');
for (const [id, label, amount] of [['EX-01a', 'zero', 0], ['EX-01b', 'negative', -50], ['EX-01c', 'string "50"', '50'], ['EX-01d', 'NaN', NaN], ['EX-01e', 'Infinity', Infinity], ['EX-01f', '1e308', 1e308], ['EX-01g', 'null', null]]) {
  await edgeCase(id, 'expenses', `Expense with amount ${label} is rejected by the server`, 'deny', amount === Infinity || amount === 1e308 ? 'medium' : 'high', () => expectDeny(() => addDoc(collection(eu.c.db, 'expenses'), rawExpense(eu, { amount }))));
}
await edgeCase('EX-02', 'expenses', 'Expense with amount 0.01 (smallest valid) is accepted', 'allow', 'high', () => expectAllow(() => createExpense(eu.c, mkExpense(eu, { amount: 0.01, payers: [{ uid: eu.uid, name: 'e', amount: 0.01 }], participants: [{ uid: eu.uid, name: 'e', share: 0.01 }] }), { skipNotify: true })));
await edgeCase('EX-03', 'expenses', 'Cannot create an expense in another user\'s name (createdBy forged)', 'deny', 'critical', () => expectDeny(() => addDoc(collection(X.c.db, 'expenses'), rawExpense(X, { createdBy: A.uid }))));
await edgeCase('EX-04', 'expenses', 'Cannot create an expense that excludes yourself from memberIds', 'deny', 'high', () => expectDeny(() => addDoc(collection(X.c.db, 'expenses'), rawExpense(X, { memberIds: [A.uid] }))));
await edgeCase('EX-05', 'expenses', 'Participant shares must add up to the bill (100 bill, shares total 10)', 'deny', 'high', () =>
  expectDeny(() => addDoc(collection(eu.c.db, 'expenses'), rawExpense(eu, { participants: [{ uid: eu.uid, name: 'e', share: 5 }, { uid: A.uid, name: 'a', share: 5 }], payers: [{ uid: eu.uid, name: 'e', amount: 100 }] }))));
await edgeCase('EX-06', 'expenses', 'Payer amounts must add up to the bill (bill 100, payers total 500)', 'deny', 'high', () =>
  expectDeny(() => addDoc(collection(eu.c.db, 'expenses'), rawExpense(eu, { payers: [{ uid: eu.uid, name: 'e', amount: 500 }] }))));
await edgeCase('EX-07', 'expenses', 'Negative participant share is rejected (would invert debts)', 'deny', 'high', () =>
  expectDeny(() => addDoc(collection(eu.c.db, 'expenses'), rawExpense(eu, { participants: [{ uid: eu.uid, name: 'e', share: 200 }, { uid: A.uid, name: 'a', share: -100 }] }))));
await edgeCase('EX-08', 'expenses', 'You cannot impose an expense (a debt) on someone who has not agreed / is not a friend', 'deny', 'high', () =>
  expectDeny(() => createExpense(X.c, mkExpense(X, { participants: [{ uid: X.uid, name: 'm', share: 0 }, { uid: A.uid, name: 'Alice', share: 100 }] }), { skipNotify: true })));
await edgeCase('EX-09', 'expenses', 'Non-member cannot read, edit or soft-delete an expense', 'deny', 'critical', async () => {
  const id = await createExpense(A.c, mkExpense(A, { participants: [{ uid: A.uid, name: 'a', share: 50 }, { uid: B.uid, name: 'b', share: 50 }] }), { skipNotify: true });
  const res = await Promise.all([attempt(() => getDoc(doc(X.c.db, 'expenses', id))), attempt(() => updateDoc(doc(X.c.db, 'expenses', id), { deleted: true })), attempt(() => getDocs(q.myExpenses(X.c, A.uid)))]);
  const leaks = res.filter((r) => r.allowed).length;
  return { pass: leaks === 0, observed: leaks ? `${leaks}/3 operations allowed` : 'all denied' };
});
await edgeCase('EX-10', 'expenses', 'Hard delete is blocked (soft delete only)', 'deny', 'medium', async () => {
  const id = await createExpense(A.c, mkExpense(A), { skipNotify: true });
  return expectDeny(() => deleteDoc(doc(A.c.db, 'expenses', id)));
});
await edgeCase('EX-11', 'expenses', 'Only the creator may soft-delete an expense (participant B deletes A\'s expense)', 'deny', 'medium', async () => {
  const id = await createExpense(A.c, mkExpense(A, { participants: [{ uid: A.uid, name: 'a', share: 50 }, { uid: B.uid, name: 'b', share: 50 }] }), { skipNotify: true });
  return expectDeny(() => updateDoc(doc(B.c.db, 'expenses', id), { deleted: true, updatedAt: serverTimestamp() }));
});
await edgeCase('EX-12', 'expenses', 'Unicode / emoji / RTL description round-trips unchanged', 'allow', 'medium', async () => {
  const text = 'डिनर 🍕 – café «naïve» مطعم 😀';
  const id = await createExpense(A.c, mkExpense(A, { description: text }), { skipNotify: true });
  const back = (await getDoc(doc(A.c.db, 'expenses', id))).data().description;
  return { pass: back === text, observed: back === text ? 'identical' : `mutated: ${back}` };
});
await edgeCase('EX-13', 'expenses', 'Description over Firestore\'s 1 MiB document limit is rejected cleanly', 'reject', 'low', async () => {
  const a = await attempt(() => createExpense(A.c, mkExpense(A, { description: 'x'.repeat(1_100_000) }), { skipNotify: true }));
  return { pass: !a.allowed, observed: a.allowed ? 'accepted' : `rejected (${a.code})` };
});
await edgeCase('EX-14', 'expenses', 'Absurdly long description (50,000 chars) is capped by the server', 'deny', 'low', async () => {
  const a = await attempt(() => createExpense(A.c, mkExpense(A, { description: 'y'.repeat(50_000) }), { skipNotify: true }));
  return { pass: !a.allowed, observed: a.allowed ? 'ALLOWED: no server-side length limit (UI also has none)' : `rejected (${a.code})` };
});
await edgeCase('EX-15', 'expenses', 'Equal split of 100.00 between 3 people sums to exactly 100.00', 'sum == amount', 'high', async () => {
  const naive = [100 / 3, 100 / 3, 100 / 3].reduce((a, b) => a + b, 0);
  const fixed = equalShares(100, ['a', 'b', 'c']);
  return { pass: Math.abs(fixed.reduce((a, b) => a + b, 0) - 100) < 1e-9, observed: `cent-aware split ${JSON.stringify(fixed)}; naive 100/3 x3 = ${naive}` };
});
await edgeCase('EX-16', 'expenses', 'Expense with 100 participants: creation latency with sequential notification fan-out < 5 s', '< 5000 ms', 'medium', async () => {
  const members = await Promise.all(Array.from({ length: 100 }, (_, i) => mkUser(`big${i}`, { username: false })));
  const shares = equalShares(1000, members.map((m) => m.uid));
  const payer = members[0];
  const t0 = performance.now();
  await createExpense(payer.c, { groupId: null, groupName: 'Friends', description: 'Mega party', amount: 1000, createdBy: payer.uid,
    payers: [{ uid: payer.uid, name: payer.name, amount: 1000 }], participants: members.map((m, i) => ({ uid: m.uid, name: m.name, share: shares[i] })) });
  const ms = performance.now() - t0;
  return { pass: ms < 5000, observed: `${Math.round(ms)} ms for 1 expense + 99 sequential notification writes (emulator)` };
});

// ============================================================= LISTS / QUERIES USED BY THE UI
await edgeCase('Q-01', 'queries', 'Group screen: a member who is not in every expense can still load the group\'s expense list', 'allow', 'critical', async () => {
  const gid = await createGroup(A.c, { name: 'Flat', createdBy: A.uid, members: { [A.uid]: { name: 'A', email: A.email }, [B.uid]: { name: 'B', email: B.email }, [C.uid]: { name: 'C', email: C.email } } });
  await createExpense(A.c, mkExpense(A, { groupId: gid, groupName: 'Flat', participants: [{ uid: A.uid, name: 'a', share: 50 }, { uid: B.uid, name: 'b', share: 50 }] }), { skipNotify: true });
  const a = await attempt(() => getDocs(q.groupExpenses(C.c, gid))); // carol is in the group but not in that expense
  return { pass: a.allowed, observed: a.allowed ? 'loaded' : `${a.code} — group screen will show an error for Carol (Watch: lib/services/expense_repository.dart watchGroupExpenses)` };
});
await edgeCase('Q-02', 'queries', 'Group screen: group settlements list loads for a member not party to every settlement', 'allow', 'critical', async () => {
  const gid = await createGroup(A.c, { name: 'Flat2', createdBy: A.uid, members: { [A.uid]: { name: 'A', email: A.email }, [B.uid]: { name: 'B', email: B.email }, [C.uid]: { name: 'C', email: C.email } } });
  await recordSettlement(A.c, { groupId: gid, fromUid: A.uid, fromName: 'A', toUid: B.uid, toName: 'B', amount: 5 });
  const a = await attempt(() => getDocs(q.groupSettlementsForTest ? null : query(collection(C.c.db, 'settlements'), where('groupId', '==', gid), fb.orderBy('createdAt', 'desc'))));
  return { pass: a.allowed, observed: a.allowed ? 'loaded' : `${a.code} (watchGroupSettlements)` };
});
await edgeCase('Q-03', 'queries', 'Home screen queries (expenses / friends / groups / settlements) work for a user with data', 'allow', 'critical', async () => {
  const r = await Promise.all([q.myExpenses(A.c, A.uid), q.friends(A.c, A.uid), q.groups(A.c, A.uid), q.settlements(A.c, A.uid)].map((qq) => attempt(() => getDocs(qq))));
  const bad = r.filter((x) => !x.allowed);
  return { pass: bad.length === 0, observed: bad.length ? bad.map((b) => b.code).join(',') : 'all 4 loaded' };
});

// ============================================================= SETTLEMENTS
await edgeCase('ST-01', 'settlements', 'Settlements are immutable (update and delete both blocked)', 'deny', 'high', async () => {
  const sid = (await addDoc(collection(A.c.db, 'settlements'), { groupId: null, fromUid: A.uid, fromName: 'a', toUid: B.uid, toName: 'b', amount: 10, memberIds: [A.uid, B.uid], createdAt: serverTimestamp() })).id;
  const r = await Promise.all([attempt(() => updateDoc(doc(A.c.db, 'settlements', sid), { amount: 1 })), attempt(() => deleteDoc(doc(A.c.db, 'settlements', sid)))]);
  return { pass: r.every((x) => !x.allowed), observed: r.map((x) => (x.allowed ? 'ALLOWED' : 'denied')).join(' / ') };
});
for (const [id, label, amount] of [['ST-02a', 'zero', 0], ['ST-02b', 'negative', -10]]) {
  await edgeCase(id, 'settlements', `Settlement with ${label} amount is rejected`, 'deny', 'high', () =>
    expectDeny(() => recordSettlement(A.c, { fromUid: A.uid, fromName: 'a', toUid: B.uid, toName: 'b', amount })));
}
await edgeCase('ST-03', 'settlements', 'A payee cannot fabricate a payment "from" someone else to themselves', 'deny', 'critical', async () =>
  expectDeny(() => addDoc(collection(X.c.db, 'settlements'), { groupId: null, fromUid: A.uid, fromName: 'Alice', toUid: X.uid, toName: 'm', amount: 999, memberIds: [A.uid, X.uid], createdAt: serverTimestamp() })));
await edgeCase('ST-04', 'settlements', 'Settlement between two strangers (neither is the caller) is rejected', 'deny', 'high', async () =>
  expectDeny(() => addDoc(collection(X.c.db, 'settlements'), { groupId: null, fromUid: A.uid, fromName: 'a', toUid: B.uid, toName: 'b', amount: 5, memberIds: [A.uid, B.uid, X.uid], createdAt: serverTimestamp() })));

// ============================================================= NOTIFICATIONS
await edgeCase('NO-01', 'notifications', 'Cannot forge the actor of a notification', 'deny', 'high', () =>
  expectDeny(() => addDoc(collection(doc(collection(X.c.db, 'notifications'), A.uid), 'items'), { title: 'x', body: 'y', type: 'expense', read: false, actorUid: B.uid, createdAt: serverTimestamp() })));
await edgeCase('NO-02', 'notifications', 'Cannot read another user\'s notification inbox', 'deny', 'critical', () =>
  expectDeny(() => getDocs(q.notifications(X.c, A.uid))));
await edgeCase('NO-03', 'notifications', 'A stranger cannot flood your inbox (200 notifications from a non-friend)', 'deny / rate-limit', 'medium', async () => {
  const victim = await mkUser('nvictim');
  const res = await Promise.all(Array.from({ length: 200 }, (_, i) => attempt(() => setDoc(
    notifRef(X.c.db, { toUid: victim.uid, type: 'expense', entityId: `fake${i}` }),
    notifBody({ toUid: victim.uid, actorUid: X.uid, type: 'expense', entityId: `fake${i}`, title: `Spam ${i}`, body: 'buy now' })))));
  const accepted = res.filter((r) => r.allowed).length;
  return { pass: accepted === 0, observed: `${accepted}/200 spam notifications delivered to a user who never interacted with the sender` };
});
await edgeCase('NO-05', 'notifications', 'A real expense still notifies the other participant (bell shows "New expense")', 'delivered', 'high', async () => {
  const id = await createExpense(A.c, mkExpense(A, { description: 'Notify me', participants: [{ uid: A.uid, name: 'a', share: 50 }, { uid: B.uid, name: 'b', share: 50 }] }));
  const snap = await getDocs(q.notifications(B.c, B.uid));
  const hit = snap.docs.find((d) => d.id === `expense_${id}`);
  return { pass: !!hit && hit.data().title === 'New expense added', observed: hit ? `delivered as ${hit.id}` : 'not delivered' };
});
await edgeCase('NO-06', 'notifications', 'Replaying a notification for the same event is rejected (one event = one notification)', 'deny', 'medium', async () => {
  const id = await createExpense(A.c, mkExpense(A, { description: 'Replay', participants: [{ uid: A.uid, name: 'a', share: 50 }, { uid: B.uid, name: 'b', share: 50 }] }));
  const n = { toUid: B.uid, actorUid: A.uid, type: 'expense', entityId: id, title: 'Again', body: 'again' };
  return expectDeny(() => setDoc(notifRef(A.c.db, n), notifBody(n)));
});
await edgeCase('NO-07', 'notifications', 'A notification for an expense the recipient is not part of is rejected', 'deny', 'high', async () => {
  const id = await createExpense(A.c, mkExpense(A, { description: 'Private', participants: [{ uid: A.uid, name: 'a', share: 50 }, { uid: B.uid, name: 'b', share: 50 }] }), { skipNotify: true });
  const n = { toUid: D.uid, actorUid: A.uid, type: 'expense', entityId: id, title: 'x', body: 'y' };
  return expectDeny(() => setDoc(notifRef(A.c.db, n), notifBody(n)));
});
await edgeCase('NO-04', 'notifications', '"Clear all" works when the inbox has more than 500 notifications (chunked deletes)', 'success', 'high', async () => {
  const victim = await mkUser('nclear');
  // 600 legacy notifications, written with the emulator admin token (clients can no longer create them in bulk).
  await adminBatchWrite(Array.from({ length: 600 }, (_, i) => ({ path: `notifications/${victim.uid}/items/seed${i}`, fields: { title: `n${i}`, body: 'b', type: 'expense', read: false, actorUid: 'seed', entityId: `seed${i}`, createdAt: new Date() } })));
  const items = await getDocs(q.notifications(victim.c, victim.uid));
  const a = await attempt(async () => { // NotificationRepository.clearAll: chunks of 400, in parallel
    const jobs = [];
    for (let i = 0; i < items.docs.length; i += 400) { const b = writeBatch(victim.c.db); items.docs.slice(i, i + 400).forEach((d) => b.delete(d.ref)); jobs.push(b.commit()); }
    await Promise.all(jobs);
  });
  const left = (await getDocs(q.notifications(victim.c, victim.uid))).size;
  return { pass: items.size >= 600 && a.allowed && left === 0, observed: `${items.size} notifications → clearAll ${a.allowed ? 'ok' : `FAILED (${a.code})`}, ${left} left` };
});

// ============================================================= GROUP ROLES, DESCRIPTION LIMITS (P1 additions)
const gi = (...us) => Object.fromEntries(us.map((u) => [u.uid, { name: u.name, email: u.email }]));
await edgeCase('GR-05', 'groups', 'The group creator can add a friend to an existing group', 'allow', 'high', async () => {
  const gid = await createGroup(A.c, { name: 'Grow', createdBy: A.uid, members: gi(A, B) });
  return expectAllow(() => updateDoc(doc(A.c.db, 'groups', gid), { memberIds: [A.uid, B.uid, C.uid], 'memberInfo': gi(A, B, C) }));
});
await edgeCase('GR-06', 'groups', 'A member cannot add a stranger (non-friend) to an existing group', 'deny', 'high', async () => {
  const gid = await createGroup(A.c, { name: 'Closed', createdBy: A.uid, members: gi(A, B) });
  return expectDeny(() => updateDoc(doc(B.c.db, 'groups', gid), { memberIds: [A.uid, B.uid, X.uid], memberInfo: gi(A, B, X) }));
});
await edgeCase('GR-07', 'groups', 'A member can leave a group voluntarily', 'allow', 'high', async () => {
  const gid = await createGroup(A.c, { name: 'Leave', createdBy: A.uid, members: gi(A, B, C) });
  return expectAllow(() => updateDoc(doc(C.c.db, 'groups', gid), { memberIds: [A.uid, B.uid], memberInfo: gi(A, B) }));
});
await edgeCase('GR-08', 'groups', 'The group creator (admin) can remove another member', 'allow', 'high', async () => {
  const gid = await createGroup(A.c, { name: 'Admin', createdBy: A.uid, members: gi(A, B, C) });
  return expectAllow(() => updateDoc(doc(A.c.db, 'groups', gid), { memberIds: [A.uid, C.uid], memberInfo: gi(A, C) }));
});
await edgeCase('GR-09', 'groups', 'A non-admin member cannot remove ANOTHER non-admin member', 'deny', 'medium', async () => {
  const gid = await createGroup(A.c, { name: 'Peers', createdBy: A.uid, members: gi(A, B, C) });
  return expectDeny(() => updateDoc(doc(B.c.db, 'groups', gid), { memberIds: [A.uid, B.uid], memberInfo: gi(A, B) })); // B removes C
});
await edgeCase('GR-10', 'groups', 'A group of up to 9 members (creator + 8 friends) is accepted', 'allow', 'medium', async () => {
  const friends = await Promise.all(Array.from({ length: 8 }, (_, i) => mkUser(`gf${i}`, { username: false })));
  await Promise.all(friends.map((f) => befriend(A, f)));
  return expectAllow(() => createGroup(A.c, { name: 'Nine', createdBy: A.uid, members: gi(A, ...friends) }));
});
await edgeCase('GR-11', 'groups', 'A group with 10 members in one write is rejected (rules can only verify 9 friendships per request)', 'deny', 'low', async () => {
  const friends = await Promise.all(Array.from({ length: 9 }, (_, i) => mkUser(`gg${i}`, { username: false })));
  await Promise.all(friends.map((f) => befriend(A, f)));
  return expectDeny(() => createGroup(A.c, { name: 'Ten', createdBy: A.uid, members: gi(A, ...friends) }));
});
for (const [cid, label, len, expectOk] of [['EX-17a', '1-character', 1, false], ['EX-17b', '2-character', 2, true], ['EX-17c', '100-character', 100, true], ['EX-17d', '101-character', 101, false]]) {
  await edgeCase(cid, 'expenses', `A ${label} description is ${expectOk ? 'accepted' : 'rejected'} by the server`, expectOk ? 'allow' : 'deny', 'high', async () => {
    const run = () => createExpense(A.c, mkExpense(A, { description: 'd'.repeat(len) }), { skipNotify: true });
    return expectOk ? expectAllow(run) : expectDeny(run);
  });
}
await edgeCase('EX-18', 'expenses', 'An expense cannot be filed under a group the caller does not belong to', 'deny', 'high', async () => {
  const gid = await createGroup(A.c, { name: 'Mine', createdBy: A.uid, members: gi(A, B) });
  return expectDeny(() => createExpense(X.c, mkExpense(X, { groupId: gid, groupName: 'Mine' }), { skipNotify: true }));
});
await edgeCase('EX-19', 'expenses', 'Only the creator can soft-delete: creator succeeds', 'allow', 'high', async () => {
  const id = await createExpense(A.c, mkExpense(A, { description: 'Mine to delete', participants: [{ uid: A.uid, name: 'a', share: 50 }, { uid: B.uid, name: 'b', share: 50 }] }), { skipNotify: true });
  return expectAllow(() => updateDoc(doc(A.c.db, 'expenses', id), { deleted: true, updatedAt: serverTimestamp() }));
});

mkdirSync(dirname(OUT), { recursive: true });
const fails = results.filter((r) => r.status === 'fail');
writeFileSync(OUT, JSON.stringify({ generatedAt: new Date().toISOString(), total: results.length, passed: results.length - fails.length, failed: fails.length, cases: results }, null, 2));
console.log(`\n${results.length} cases, ${results.length - fails.length} passed, ${fails.length} failed → ${OUT}`);
process.exit(0);

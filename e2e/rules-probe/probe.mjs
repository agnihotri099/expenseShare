// Proves three rules mechanisms against the Firestore emulator before the real rules depend on them.
import { readFileSync } from 'node:fs';
process.env.E2E_PROJECT = 'probe-rules';
const L = await import('../load/lib.mjs');
const { makeClient, signUp, doc, collection, setDoc, getDocs, query, where, orderBy, writeBatch, serverTimestamp, fb } = L;
const rules = readFileSync(new URL('./probe.rules', import.meta.url), 'utf8');
const r = await fetch(`http://127.0.0.1:8080/emulator/v1/projects/probe-rules:securityRules`, { method: 'PUT', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ rules: { files: [{ name: 'firestore.rules', content: rules }] } }) });
console.log('load rules', r.status, await r.text());
const mk = async (t) => { const c = makeClient(t); const u = await signUp(c, { name: t, email: `${t}.${Math.random().toString(36).slice(2, 6)}@probe.test`, password: 'Passw0rdProbe' }); return { c, uid: u.uid }; };
const [a, b, c3] = [await mk('pa'), await mk('pb'), await mk('pc')];
const code = (e) => e.code ?? e.message;
const t = async (fn) => { try { return { ok: true, v: await fn() }; } catch (e) { return { ok: false, e: code(e) }; } };

// P1: group member c3 lists group expenses where c3 is NOT in memberIds
const gid = (await fb.addDoc(collection(a.c.db, 'groups'), { memberIds: [a.uid, b.uid, c3.uid] })).id;
await setDoc(doc(a.c.db, 'expenses', 'e1'), { groupId: gid, memberIds: [a.uid, b.uid], createdBy: a.uid, createdAt: serverTimestamp(), amount: 1 });
const p1 = await t(() => getDocs(query(collection(c3.c.db, 'expenses'), where('groupId', '==', gid), orderBy('createdAt', 'desc'))));
console.log('P1 group-member list query via get():', p1.ok ? `OK (${p1.v.size} docs)` : p1.e);
const outsider = await mk('po');
const p1b = await t(() => getDocs(query(collection(outsider.c.db, 'expenses'), where('groupId', '==', gid))));
console.log('P1 outsider list query (must be denied):', p1b.ok ? 'ALLOWED!' : p1b.e);

// P2: expense + N notifications in one batch, each getAfter on the same expense
for (const n of [9, 19, 20, 21, 50, 99]) {
  const others = await Promise.all(Array.from({ length: n }, (_, i) => `u${n}_${i}`).map(async (x) => x));
  const eid = `big${n}`;
  const batch = writeBatch(a.c.db);
  batch.set(doc(a.c.db, 'expenses', eid), { groupId: null, memberIds: [a.uid, ...others], createdBy: a.uid, createdAt: serverTimestamp(), amount: 1 });
  for (const o of others) batch.set(doc(collection(doc(collection(a.c.db, 'notifications'), o), 'items'), `expense_${eid}`), { actorUid: a.uid, entityId: eid, read: false, type: 'expense' });
  const res = await t(() => batch.commit());
  console.log(`P2 batch with ${n} notifications (getAfter same doc):`, res.ok ? 'OK' : res.e);
}

// P3: access-call limit enforced?
for (let i = 1; i <= 12; i++) await setDoc(doc(a.c.db, 'g', String(i)), { x: 1 });
const p3 = await t(() => getDocs(collection(a.c.db, 'limit')));
console.log('P3 rule needing 12 distinct get() calls:', p3.ok ? 'ALLOWED (limit NOT enforced by emulator)' : p3.e);
process.exit(0);

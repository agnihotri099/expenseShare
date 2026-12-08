// Seeds the emulators with the fixed fixtures the on-device UI suite logs in with.
//   alice / bob / carol (verified, usernames set, mutual friends), group "Flat" with all three,
//   expense 1 = all three, expense 2 = alice+bob only (carol deliberately NOT a participant).
import { makeClient, markEmailVerified, clearEmulators, signUp, ensureProfile, claimUsername, befriend,
  createGroup, createExpense, equalShares, closeClient } from './lib.mjs';
if (!process.env.NO_CLEAR) await clearEmulators();
export const PASSWORD = 'Passw0rdE2e';
const mk = async (tag, name) => {
  const c = makeClient(tag);
  const email = `${tag}.ui@e2e.test`;
  const user = await signUp(c, { name, email, password: PASSWORD });
  await markEmailVerified(user.uid); await user.getIdToken(true);
  await ensureProfile(c, c.auth.currentUser); await claimUsername(c, `${tag}_ui`);
  return { tag, name, email, uid: user.uid, c };
};
const [alice, bob, carol] = [await mk('alice', 'Alice Anders'), await mk('bob', 'Bob Brown'), await mk('carol', 'Carol Clark')];
for (const [a, b] of [[alice, bob], [alice, carol], [bob, carol]]) await befriend(a, b);
const members = Object.fromEntries([alice, bob, carol].map((u) => [u.uid, { name: u.name, email: u.email }]));
const gid = await createGroup(alice.c, { name: 'Flat', createdBy: alice.uid, members });
const sh3 = equalShares(90, [alice.uid, bob.uid, carol.uid]);
await createExpense(alice.c, { groupId: gid, groupName: 'Flat', description: 'Groceries', amount: 90, createdBy: alice.uid,
  payers: [{ uid: alice.uid, name: alice.name, amount: 90 }], participants: [alice, bob, carol].map((u, i) => ({ uid: u.uid, name: u.name, share: sh3[i] })) });
await createExpense(alice.c, { groupId: gid, groupName: 'Flat', description: 'Taxi (Alice+Bob only)', amount: 40, createdBy: alice.uid,
  payers: [{ uid: alice.uid, name: alice.name, amount: 40 }], participants: [alice, bob].map((u) => ({ uid: u.uid, name: u.name, share: 20 })) });
console.log('seeded', { group: gid, users: [alice, bob, carol].map((u) => u.email) });
for (const u of [alice, bob, carol]) await closeClient(u.c);
process.exit(0);

// Shared helpers for the ExpenseShare load / edge-case suites.
// Talks ONLY to the local Firebase emulators (project "demo-e2e") - never to production.
import { initializeApp, deleteApp } from 'firebase/app';
import {
  getAuth, connectAuthEmulator, createUserWithEmailAndPassword, signInWithEmailAndPassword,
  updateProfile, reload, signOut,
} from 'firebase/auth';
import {
  getFirestore, connectFirestoreEmulator, doc, collection, setDoc, getDoc, getDocs, addDoc, updateDoc,
  deleteDoc, query, where, orderBy, limit, onSnapshot, runTransaction, writeBatch, serverTimestamp,
  terminate, clearIndexedDbPersistence,
} from 'firebase/firestore';
import { monitorEventLoopDelay } from 'node:perf_hooks';
import { readFileSync } from 'node:fs';

// The Android app's default Firebase app is built from google-services.json (project id below). The emulators
// namespace data by project id, so the harness must use the same id. All traffic goes to localhost emulators only.
export const PROJECT = process.env.E2E_PROJECT ?? 'splitwise-81abe';
export const AUTH_HOST = process.env.AUTH_HOST ?? '127.0.0.1';
export const FS_HOST = process.env.FS_HOST ?? '127.0.0.1';
export const AUTH_URL = `http://${AUTH_HOST}:9099`;

export const fb = {
  initializeApp, deleteApp, getAuth, connectAuthEmulator, createUserWithEmailAndPassword,
  signInWithEmailAndPassword, updateProfile, reload, signOut, getFirestore, connectFirestoreEmulator,
  doc, collection, setDoc, getDoc, getDocs, addDoc, updateDoc, deleteDoc, query, where, orderBy, limit,
  onSnapshot, runTransaction, writeBatch, serverTimestamp, terminate,
};

// ---------------------------------------------------------------- metrics
export class Metrics {
  constructor() { this.ops = new Map(); this.errors = new Map(); }
  record(op, ms, ok, code) {
    if (!this.ops.has(op)) this.ops.set(op, { samples: [], fail: 0 });
    const o = this.ops.get(op);
    if (ok) o.samples.push(ms); else {
      o.fail++;
      const k = `${op}:${code}`;
      this.errors.set(k, (this.errors.get(k) ?? 0) + 1);
    }
  }
  async time(op, fn) {
    const t0 = performance.now();
    try { const r = await fn(); this.record(op, performance.now() - t0, true); return r; }
    catch (e) { this.record(op, performance.now() - t0, false, e.code ?? e.name ?? 'error'); throw e; }
  }
  summary() {
    const out = {};
    for (const [op, { samples, fail }] of this.ops) {
      const s = [...samples].sort((a, b) => a - b);
      const pct = (p) => (s.length ? s[Math.min(s.length - 1, Math.floor((p / 100) * s.length))] : null);
      out[op] = {
        ok: s.length, failed: fail,
        min: s[0] ?? null, p50: pct(50), p95: pct(95), p99: pct(99), max: s[s.length - 1] ?? null,
        mean: s.length ? s.reduce((a, b) => a + b, 0) / s.length : null,
      };
    }
    return out;
  }
}

export function startLagMonitor() {
  const h = monitorEventLoopDelay({ resolution: 10 });
  h.enable();
  return () => { h.disable(); return { p50: h.percentile(50) / 1e6, p99: h.percentile(99) / 1e6, max: h.max / 1e6 }; };
}

// ---------------------------------------------------------------- client factory
let appCounter = 0;
export function makeClient(label) {
  const app = initializeApp({ apiKey: 'fake-api-key', projectId: PROJECT, appId: 'e2e' }, `${label}-${appCounter++}`);
  const auth = getAuth(app);
  connectAuthEmulator(auth, AUTH_URL, { disableWarnings: true });
  const db = getFirestore(app);
  connectFirestoreEmulator(db, FS_HOST, 8080);
  return { app, auth, db };
}

export async function closeClient(c) { try { await terminate(c.db); await deleteApp(c.app); } catch {} }

export async function markEmailVerified(uid) {
  const res = await fetch(`${AUTH_URL}/identitytoolkit.googleapis.com/v1/accounts:update?key=fake`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: 'Bearer owner' },
    body: JSON.stringify({ localId: uid, emailVerified: true }),
  });
  if (!res.ok) throw new Error(`verify failed ${res.status}`);
}

/** The emulator caches rules per project when the project is first used, so file edits do not always reach it.
 *  Push the repo's firestore.rules to the project explicitly: every suite then tests the CURRENT rules file. */
export async function loadRules(project = PROJECT) {
  const content = readFileSync(new URL('../../firestore.rules', import.meta.url), 'utf8');
  const res = await fetch(`http://${FS_HOST}:8080/emulator/v1/projects/${project}:securityRules`, {
    method: 'PUT', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ rules: { files: [{ name: 'firestore.rules', content }] } }),
  });
  if (!res.ok) throw new Error(`could not load firestore.rules into the emulator: ${res.status} ${await res.text()}`);
}

export async function clearEmulators() {
  for (const p of new Set([PROJECT, 'demo-e2e', 'splitwise-81abe'])) {
    await fetch(`${AUTH_URL}/emulator/v1/projects/${p}/accounts`, { method: 'DELETE' });
    await fetch(`http://${FS_HOST}:8080/emulator/v1/projects/${p}/databases/(default)/documents`, { method: 'DELETE' });
    await loadRules(p);
  }
}

// ---------------------------------------------------------------- app-shaped operations
// These mirror lib/services/*.dart write-for-write so the security rules see the same payloads.

export async function signUp(c, { name, email, password }) {
  const cred = await createUserWithEmailAndPassword(c.auth, email, password);
  await updateProfile(cred.user, { displayName: name });
  return cred.user;
}

/** FirestoreUserProfileRepository.ensureProfile */
export async function ensureProfile(c, user) {
  const ref = doc(c.db, 'users', user.uid);
  const snap = await getDoc(ref);
  if (!snap.exists()) {
    await setDoc(ref, {
      email: user.email.toLowerCase(), emailVerified: user.emailVerified, displayName: user.displayName ?? user.email.split('@')[0],
      defaultCurrency: 'USD', locale: 'en-US', timezone: 'IST',
      notificationPrefs: { push: true, email: false, reminders: true },
      status: 'active', schemaVersion: 1, createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    });
  }
}

/** FirebaseAuthRepository.claimUsername */
export async function claimUsername(c, username) {
  const user = c.auth.currentUser;
  await reload(user);
  if (!user.emailVerified) throw Object.assign(new Error('email-not-verified'), { code: 'app/email-not-verified' });
  await user.getIdToken(true);
  const normalized = username.trim().toLowerCase();
  if (!/^[a-z0-9_]{3,20}$/.test(normalized)) throw Object.assign(new Error('invalid-username'), { code: 'app/invalid-username' });
  const usernameRef = doc(c.db, 'usernames', normalized);
  const profileRef = doc(c.db, 'users', user.uid);
  await runTransaction(c.db, async (t) => {
    const u = await t.get(usernameRef);
    const p = await t.get(profileRef);
    if (u.exists() && u.data().uid !== user.uid) throw Object.assign(new Error('taken'), { code: 'app/username-taken' });
    const cur = p.data()?.username;
    if (typeof cur === 'string' && cur.toLowerCase() !== normalized) {
      const old = doc(c.db, 'usernames', cur.toLowerCase());
      const os = await t.get(old);
      if (os.data()?.uid === user.uid) t.delete(old);
    }
    t.set(usernameRef, { uid: user.uid, createdAt: serverTimestamp() });
    t.set(profileRef, {
      emailVerified: true,
      ...(!p.exists() ? { email: user.email.toLowerCase(), displayName: user.displayName ?? '', status: 'active', schemaVersion: 1, createdAt: serverTimestamp() } : {}),
      username: normalized, updatedAt: serverTimestamp(),
    }, { merge: true });
  });
}

export const requestDocumentId = (a, b) => {
  const [x, y] = [a, b].sort();
  return `request_${x.length}_${x}_${y}`;
};

// ---- notifications: mirrors lib/services/notification_repository.dart (deterministic id `<type>_<entityId>`)
export const CHUNK = 8;
export const notifRef = (db, n) => doc(collection(doc(collection(db, 'notifications'), n.toUid), 'items'), `${n.type}_${n.entityId}`);
export const notifBody = (n) => ({
  title: n.title, body: n.body, type: n.type, read: false, actorUid: n.actorUid, entityId: n.entityId,
  ...(n.type === 'friend_request' ? { requestId: n.entityId } : {}),
  ...(n.actorName ? { actorName: n.actorName } : {}), ...(n.actorEmail ? { actorEmail: n.actorEmail } : {}),
  createdAt: serverTimestamp(),
});
/** NotificationRepository.sendAll: parallel chunked batches; returns how many failed. */
export async function sendAllNotifications(c, list) {
  let failed = 0;
  const jobs = [];
  for (let i = 0; i < list.length; i += CHUNK) {
    const batch = writeBatch(c.db);
    const chunk = list.slice(i, i + CHUNK);
    chunk.forEach((n) => batch.set(notifRef(c.db, n), notifBody(n)));
    jobs.push(batch.commit().catch(() => { failed += chunk.length; }));
  }
  await Promise.all(jobs);
  return failed;
}

/** FriendRepository.sendFriendRequest (registered recipient path): ONE transaction = request + notification. */
export async function sendFriendRequest(c, { senderUid, recipientUid, senderName = 'Sender', senderEmail }) {
  const recipient = await getDoc(doc(c.db, 'users', recipientUid));
  if (!recipient.exists()) return 'notFound';
  const norm = recipient.data().email.toLowerCase();
  const ref = doc(c.db, 'friendships', requestDocumentId(senderUid, recipientUid));
  const created = await runTransaction(c.db, async (t) => {
    const e = await t.get(ref);
    if (e.exists()) return false;
    t.set(ref, {
      ownerUid: senderUid, friendUid: recipientUid, friendName: recipient.data().displayName, friendEmail: norm,
      status: 'requested', memberUids: [senderUid, recipientUid], createdAt: serverTimestamp(),
    });
    const n = { toUid: recipientUid, actorUid: senderUid, actorName: senderName, actorEmail: senderEmail, type: 'friend_request', entityId: ref.id, title: 'Friend request', body: `${senderName} wants to add you as a friend.` };
    t.set(notifRef(c.db, n), notifBody(n));
    return true;
  });
  return created ? 'sent' : 'alreadyExists';
}

/** FriendRepository.acceptFriendRequest: ONE batch = request→active + deterministic mirror + notification. */
export async function acceptFriendRequest(c, { requestDocId, acceptorUid, senderUid, acceptorName = 'Acceptor' }) {
  const prof = (await getDoc(doc(c.db, 'users', senderUid))).data();
  const batch = writeBatch(c.db);
  batch.update(doc(c.db, 'friendships', requestDocId), { status: 'active' });
  batch.set(doc(c.db, 'friendships', `mirror_${requestDocId}`), {
    ownerUid: acceptorUid, friendUid: senderUid, friendName: prof.displayName, friendEmail: prof.email.toLowerCase(),
    status: 'active', memberUids: [acceptorUid, senderUid], requestId: requestDocId, createdAt: serverTimestamp(),
  });
  const n = { toUid: senderUid, actorUid: acceptorUid, actorName: acceptorName, type: 'friend', entityId: requestDocId, title: 'Friend request accepted', body: `${acceptorName} accepted your friend request.` };
  batch.set(notifRef(c.db, n), notifBody(n));
  await batch.commit();
}

/** Real request→accept flow between two logged-in test users (a sends, b accepts). */
export async function befriend(a, b) {
  await sendFriendRequest(a.c, { senderUid: a.uid, recipientUid: b.uid, senderName: a.name, senderEmail: a.email });
  await acceptFriendRequest(b.c, { requestDocId: requestDocumentId(a.uid, b.uid), acceptorUid: b.uid, senderUid: a.uid, acceptorName: b.name });
}

export const incomingRequests = (c, uid) => getDocs(query(collection(c.db, 'friendships'),
  where('friendUid', '==', uid), where('status', '==', 'requested')));

/** GroupRepository.createGroup (creator first; rules verify the others are the creator's friends). */
export async function createGroup(c, { name, createdBy, members }) {
  const ids = [createdBy, ...Object.keys(members).filter((k) => k !== createdBy)];
  const ref = await addDoc(collection(c.db, 'groups'), {
    name: name.trim(), type: 'other', memberIds: ids, memberInfo: members, createdBy,
    createdAt: serverTimestamp(), archived: false,
  });
  return ref.id;
}

/** ExpenseRepository.createExpense: expense + first notifications in one batch, the rest in parallel chunks. */
export async function createExpense(c, p, { presetId, skipNotify = false } = {}) {
  const memberIds = [...new Set([...p.payers.map((x) => x.uid), ...p.participants.map((x) => x.uid)])];
  const ref = presetId ? doc(c.db, 'expenses', presetId) : doc(collection(c.db, 'expenses'));
  const payerNames = p.payers.map((x) => x.name).join(', ');
  const text = `${payerNames} added "${p.description.trim()}" ${p.groupId ? `in ${p.groupName}` : ''}`.trim().slice(0, 300);
  const notes = skipNotify ? [] : memberIds.filter((u) => u !== p.createdBy).map((uid) => ({ toUid: uid, actorUid: p.createdBy, type: 'expense', entityId: ref.id, title: 'New expense added', body: text }));
  const head = notes.slice(0, CHUNK);
  const batch = writeBatch(c.db);
  batch.set(ref, {
    groupId: p.groupId ?? null, groupName: p.groupName ?? 'Friends', description: p.description.trim(),
    category: p.category ?? 'Food', amount: p.amount, splitType: p.splitType ?? 'equal',
    payers: p.payers, participants: p.participants, memberIds, createdBy: p.createdBy,
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(), deleted: false,
  });
  head.forEach((n) => batch.set(notifRef(c.db, n), notifBody(n)));
  await batch.commit();
  const rest = notes.slice(head.length);
  if (rest.length) await sendAllNotifications(c, rest);
  return ref.id;
}

/** SettlementRepository.recordSettlement: payment + notification in one batch; caller must be the payer. */
export async function recordSettlement(c, { groupId = null, fromUid, fromName, toUid, toName, amount }) {
  const ref = doc(collection(c.db, 'settlements'));
  const batch = writeBatch(c.db);
  batch.set(ref, { groupId, fromUid, fromName, toUid, toName, amount, memberIds: [fromUid, toUid], createdAt: serverTimestamp() });
  const n = { toUid, actorUid: fromUid, type: 'settle', entityId: ref.id, title: 'Payment received', body: `${fromName} settled up with you` };
  batch.set(notifRef(c.db, n), notifBody(n));
  await batch.commit();
  return ref.id;
}

/** Writes documents bypassing security rules (emulator admin token) - fixtures the rules deliberately forbid clients to create. */
export async function adminBatchWrite(docs) {
  const toValue = (v) => (v === null ? { nullValue: null } : typeof v === 'boolean' ? { booleanValue: v } : typeof v === 'number' ? { doubleValue: v }
    : v instanceof Date ? { timestampValue: v.toISOString() } : Array.isArray(v) ? { arrayValue: { values: v.map(toValue) } }
    : typeof v === 'object' ? { mapValue: { fields: Object.fromEntries(Object.entries(v).map(([k, x]) => [k, toValue(x)])) } } : { stringValue: String(v) });
  for (let i = 0; i < docs.length; i += 400) {
    const writes = docs.slice(i, i + 400).map(({ path, fields }) => ({
      update: { name: `projects/${PROJECT}/databases/(default)/documents/${path}`, fields: Object.fromEntries(Object.entries(fields).map(([k, v]) => [k, toValue(v)])) },
    }));
    const res = await fetch(`http://${FS_HOST}:8080/v1/projects/${PROJECT}/databases/(default)/documents:batchWrite`, {
      method: 'POST', headers: { 'Content-Type': 'application/json', Authorization: 'Bearer owner' }, body: JSON.stringify({ writes }),
    });
    if (!res.ok) throw new Error(`admin write failed ${res.status} ${await res.text()}`);
  }
}

/** Equal split in cents; the remainder cents go to the first participants so shares always sum to amount. */
export function equalShares(amount, uids) {
  const cents = Math.round(amount * 100);
  const base = Math.floor(cents / uids.length);
  const extra = cents - base * uids.length;
  return uids.map((_, i) => (base + (i < extra ? 1 : 0)) / 100);
}

// Queries used verbatim by the Dart repositories.
export const q = {
  myExpenses: (c, uid) => query(collection(c.db, 'expenses'), where('memberIds', 'array-contains', uid), orderBy('createdAt', 'desc')),
  groupExpenses: (c, gid) => query(collection(c.db, 'expenses'), where('groupId', '==', gid), orderBy('createdAt', 'desc')),
  friends: (c, uid) => query(collection(c.db, 'friendships'), where('memberUids', 'array-contains', uid)),
  groups: (c, uid) => query(collection(c.db, 'groups'), where('memberIds', 'array-contains', uid)),
  settlements: (c, uid) => query(collection(c.db, 'settlements'), where('memberIds', 'array-contains', uid), orderBy('createdAt', 'desc')),
  notifications: (c, uid) => query(collection(doc(collection(c.db, 'notifications'), uid), 'items'), orderBy('createdAt', 'desc')),
};

export const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
export async function mapLimit(items, n, fn) {
  const out = new Array(items.length); let i = 0;
  await Promise.all(Array.from({ length: Math.min(n, items.length) }, async () => {
    while (i < items.length) { const k = i++; out[k] = await fn(items[k], k); }
  }));
  return out;
}
export { doc, collection, setDoc, getDoc, getDocs, addDoc, updateDoc, deleteDoc, query, where, orderBy, limit, onSnapshot, runTransaction, writeBatch, serverTimestamp };

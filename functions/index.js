const crypto = require('node:crypto');
const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { HttpsError, onCall } = require('firebase-functions/v2/https');

initializeApp();
const db = getFirestore();
const auth = getAuth();

function keyFor(value) {
  return crypto.createHash('sha256').update(value).digest('hex');
}

function normalizeUsername(value) {
  const username = String(value ?? '').trim().toLowerCase();
  if (!/^[a-z0-9_.]{3,20}$/.test(username)) {
    throw new HttpsError('invalid-argument', 'Use 3–20 letters, numbers, dots, or underscores.');
  }
  return username;
}

function normalizePhone(value) {
  const phone = String(value ?? '').trim();
  if (!/^\+[1-9]\d{7,14}$/.test(phone)) {
    throw new HttpsError('invalid-argument', 'Use a valid international phone number.');
  }
  return phone;
}

async function enforceLookupRateLimit(request) {
  const ip = request.rawRequest.ip || 'unknown';
  const bucket = Math.floor(Date.now() / (10 * 60 * 1000));
  const ref = db.collection('_identifierLookupLimits').doc(keyFor(ip));
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const data = snap.data() || {};
    const count = data.bucket === bucket ? (data.count || 0) : 0;
    if (count >= 30) throw new HttpsError('resource-exhausted', 'Too many attempts. Please wait a few minutes and try again.');
    tx.set(ref, { bucket, count: count + 1, updatedAt: FieldValue.serverTimestamp() });
  });
}

exports.resolveLoginIdentifier = onCall({ region: 'us-central1', maxInstances: 20 }, async (request) => {
  await enforceLookupRateLimit(request);
  const identifier = String(request.data?.identifier ?? '').trim();
  if (!identifier || identifier.length > 254) throw new HttpsError('invalid-argument', 'Enter your email, username, or mobile number.');

  let mapping;
  let errorMessage;
  if (identifier.startsWith('+')) {
    const phone = normalizePhone(identifier);
    mapping = await db.collection('privatePhoneIdentifiers').doc(keyFor(phone)).get();
    errorMessage = 'Mobile number not registered.';
  } else {
    const username = normalizeUsername(identifier);
    // Spark-compatible onboarding stores normalized usernames directly.
    // Keep the legacy hashed lookup for accounts created by the old flow.
    mapping = await db.collection('usernames').doc(username).get();
    if (!mapping.exists) {
      mapping = await db.collection('privateUsernames').doc(keyFor(username)).get();
    }
    errorMessage = 'Username not found. Please check your details.';
  }
  const uid = mapping.data()?.uid;
  if (!mapping.exists || !uid) throw new HttpsError('not-found', errorMessage);
  try {
    const account = await auth.getUser(uid);
    if (!account.email) throw new Error('Email missing');
    return { email: account.email };
  } catch (_) {
    throw new HttpsError('not-found', errorMessage);
  }
});

exports.claimUsername = onCall({ region: 'us-central1' }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Please sign in again.');
  if (request.auth.token.email_verified !== true) throw new HttpsError('permission-denied', 'Please verify your email first.');

  const username = normalizeUsername(request.data?.username);
  const mappingRef = db.collection('privateUsernames').doc(keyFor(username));
  const profileRef = db.collection('users').doc(request.auth.uid);
  await db.runTransaction(async (tx) => {
    const mapping = await tx.get(mappingRef);
    const profile = await tx.get(profileRef);
    if (mapping.exists && mapping.data().uid !== request.auth.uid) {
      throw new HttpsError('already-exists', 'That username is already taken. Choose another.');
    }
    const current = profile.data()?.username?.toLowerCase();
    if (current && current !== username) {
      const oldRef = db.collection('privateUsernames').doc(keyFor(current));
      const old = await tx.get(oldRef);
      if (old.exists && old.data().uid === request.auth.uid) tx.delete(oldRef);
    }
    tx.set(mappingRef, { uid: request.auth.uid, createdAt: FieldValue.serverTimestamp() });
    tx.set(profileRef, { username, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
  });
  return { username };
});

exports.registerPhoneIdentifier = onCall({ region: 'us-central1' }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Please sign in again.');
  if (request.auth.token.email_verified !== true) throw new HttpsError('permission-denied', 'Please verify your email first.');
  const uid = request.auth.uid;
  const account = await auth.getUser(uid);
  const phone = normalizePhone(account.phoneNumber || request.auth.token.phone_number);
  const ref = db.collection('privatePhoneIdentifiers').doc(keyFor(phone));
  await db.runTransaction(async (tx) => {
    const existing = await tx.get(ref);
    if (existing.exists && existing.data().uid !== uid) {
      throw new HttpsError('already-exists', 'This mobile number is already linked to another account.');
    }
    tx.set(ref, { uid, createdAt: FieldValue.serverTimestamp() });
  });
  return { linked: true };
});

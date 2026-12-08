const crypto = require('node:crypto');
const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { HttpsError, onCall } = require('firebase-functions/v2/https');
const { defineSecret, defineString } = require('firebase-functions/params');
const nodemailer = require('nodemailer');
const { passwordResetEmail, verificationEmail } = require('./mail');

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

const GOOGLE_ONLY_MESSAGE = 'This email is registered with Google Sign-In. Please log in using Google.';
const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

/// Accounts created through Google (google.com provider, no local password)
/// must only ever sign in with Google.
function isGoogleOnly(account) {
  const providers = (account.providerData || []).map((p) => p.providerId);
  return providers.includes('google.com') && !providers.includes('password');
}

async function getUserOrNull(lookup) {
  try {
    return await lookup();
  } catch (error) {
    if (error?.code === 'auth/user-not-found') return null;
    throw error;
  }
}

async function enforceLookupRateLimit(request, { key, limit = 30 } = {}) {
  const subject = key || `ip:${request.rawRequest.ip || 'unknown'}`;
  const bucket = Math.floor(Date.now() / (10 * 60 * 1000));
  const ref = db.collection('_identifierLookupLimits').doc(keyFor(subject));
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const data = snap.data() || {};
    const count = data.bucket === bucket ? (data.count || 0) : 0;
    if (count >= limit) throw new HttpsError('resource-exhausted', 'Too many attempts. Please wait a few minutes and try again.');
    tx.set(ref, { bucket, count: count + 1, updatedAt: FieldValue.serverTimestamp() });
  });
}

exports.resolveLoginIdentifier = onCall({ region: 'us-central1', maxInstances: 20 }, async (request) => {
  await enforceLookupRateLimit(request);
  const identifier = String(request.data?.identifier ?? '').trim();
  if (!identifier || identifier.length > 254) throw new HttpsError('invalid-argument', 'Enter your email, username, or mobile number.');

  // Email: only check that the account may use a password. Unknown emails are
  // echoed back so Firebase Auth gives its usual (non-enumerating) error.
  if (identifier.includes('@')) {
    const email = identifier.toLowerCase();
    if (!EMAIL_PATTERN.test(email)) throw new HttpsError('invalid-argument', 'Please enter a valid email address.');
    const account = await getUserOrNull(() => auth.getUserByEmail(email));
    if (account && isGoogleOnly(account)) throw new HttpsError('failed-precondition', GOOGLE_ONLY_MESSAGE);
    return { email };
  }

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
  const account = await getUserOrNull(() => auth.getUser(uid));
  if (!account?.email) throw new HttpsError('not-found', errorMessage);
  if (isGoogleOnly(account)) throw new HttpsError('failed-precondition', GOOGLE_ONLY_MESSAGE);
  return { email: account.email };
});

/// Called before sending a password-reset email. Google-registered accounts
/// must not gain a local password. Unknown emails succeed silently so the
/// endpoint does not reveal which addresses have accounts.
exports.checkPasswordResetAllowed = onCall({ region: 'us-central1', maxInstances: 20 }, async (request) => {
  await enforceLookupRateLimit(request);
  const email = String(request.data?.email ?? '').trim().toLowerCase();
  if (!EMAIL_PATTERN.test(email) || email.length > 254) {
    throw new HttpsError('invalid-argument', 'Please enter a valid email address.');
  }
  const account = await getUserOrNull(() => auth.getUserByEmail(email));
  if (account && isGoogleOnly(account)) throw new HttpsError('failed-precondition', GOOGLE_ONLY_MESSAGE);
  return { allowed: true };
});

// ---------------------------------------------------------------------------
// Branded emails with a button (password reset + email verification).
//
// Setup (once):
//   firebase functions:secrets:set SMTP_URL      e.g. smtps://user:app-password@smtp.gmail.com:465
//   echo 'MAIL_FROM="ExpenseShare <you@yourdomain.com>"' > functions/.env
// If either is missing the callables answer UNAVAILABLE and the app falls back
// to Firebase's built-in (plain link) email, so nobody is left without a mail.
// ---------------------------------------------------------------------------
const SMTP_URL = defineSecret('SMTP_URL');
const MAIL_FROM = defineString('MAIL_FROM', { default: '' });

function mailTransport() {
  const url = SMTP_URL.value();
  const from = MAIL_FROM.value();
  if (!url || !from) throw new HttpsError('unavailable', 'Email sending is not configured.');
  return { transport: nodemailer.createTransport(url), from };
}

async function deliver({ transport, from }, to, email) {
  try {
    await transport.sendMail({ from, to, subject: email.subject, html: email.html, text: email.text });
  } catch (error) {
    console.error('sendMail failed', error?.code || error?.message);
    throw new HttpsError('unavailable', 'Could not send the email right now. Please try again.');
  }
}

/// Sends the password-reset email with a button. Google-only accounts are
/// refused (they must never gain a local password); unknown addresses succeed
/// silently so this endpoint does not reveal which emails have accounts.
exports.sendPasswordResetEmail = onCall({ region: 'us-central1', maxInstances: 10, secrets: [SMTP_URL] }, async (request) => {
  await enforceLookupRateLimit(request);
  const email = String(request.data?.email ?? '').trim().toLowerCase();
  if (!EMAIL_PATTERN.test(email) || email.length > 254) {
    throw new HttpsError('invalid-argument', 'Please enter a valid email address.');
  }
  // Per-address cap so nobody can mail-bomb a victim through this endpoint.
  await enforceLookupRateLimit(request, { key: `reset:${email}`, limit: 5 });
  const account = await getUserOrNull(() => auth.getUserByEmail(email));
  if (account && isGoogleOnly(account)) throw new HttpsError('failed-precondition', GOOGLE_ONLY_MESSAGE);
  if (!account) return { sent: true };
  const mailer = mailTransport();
  const url = await auth.generatePasswordResetLink(email);
  await deliver(mailer, email, passwordResetEmail({ displayName: account.displayName, url }));
  return { sent: true };
});

/// Sends the verification email with a button to the signed-in user.
exports.sendVerificationEmail = onCall({ region: 'us-central1', maxInstances: 10, secrets: [SMTP_URL] }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Please sign in again.');
  await enforceLookupRateLimit(request, { key: `verify:${request.auth.uid}`, limit: 5 });
  const account = await auth.getUser(request.auth.uid);
  if (!account.email) throw new HttpsError('failed-precondition', 'Your account has no email address.');
  if (account.emailVerified) return { sent: false, alreadyVerified: true };
  const mailer = mailTransport();
  const url = await auth.generateEmailVerificationLink(account.email);
  await deliver(mailer, account.email, verificationEmail({ displayName: account.displayName, url }));
  return { sent: true };
});

function publicProfile(uid, data) {
  if (!data || data.status === 'suspended') return null;
  return {
    uid,
    displayName: data.displayName || data.username || 'ExpenseShare user',
    username: data.username || null,
    photoUrl: data.photoUrl || null,
  };
}

async function profileFor(uid) {
  const snap = await db.collection('users').doc(uid).get();
  return snap.exists ? publicProfile(uid, snap.data()) : null;
}

/// Finds users to add as friends by username (prefix), email (exact) or
/// verified mobile number (exact, E.164). Phone matches use Firebase Auth's
/// verified number, never the client-writable `users.phone` field.
exports.searchUsers = onCall({ region: 'us-central1', maxInstances: 20 }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Please sign in again.');
  await enforceLookupRateLimit(request, { key: `uid:${request.auth.uid}`, limit: 60 });
  const query = String(request.data?.query ?? '').trim();
  if (query.length < 3 || query.length > 254) {
    throw new HttpsError('invalid-argument', 'Enter at least 3 characters.');
  }

  let matches = [];
  if (query.startsWith('+') || /^\d[\d\s-]{6,}$/.test(query)) {
    const phone = query.replace(/[\s-]/g, '');
    if (!/^\+[1-9]\d{7,14}$/.test(phone)) {
      throw new HttpsError('invalid-argument', 'Include the country code, e.g. +14155552671.');
    }
    const account = await getUserOrNull(() => auth.getUserByPhoneNumber(phone));
    if (account) matches = [await profileFor(account.uid)];
  } else if (query.includes('@') && !query.startsWith('@')) {
    const email = query.toLowerCase();
    if (!EMAIL_PATTERN.test(email)) throw new HttpsError('invalid-argument', 'Please enter a valid email address.');
    const account = await getUserOrNull(() => auth.getUserByEmail(email));
    if (account) matches = [await profileFor(account.uid)];
  } else {
    const prefix = query.replace(/^@/, '').toLowerCase();
    if (!/^[a-z0-9_.]{1,20}$/.test(prefix)) {
      throw new HttpsError('invalid-argument', 'Usernames contain only letters, numbers, dots, or underscores.');
    }
    const snap = await db.collection('users')
      .where('username', '>=', prefix)
      .where('username', '<', `${prefix}\uf8ff`)
      .limit(11)
      .get();
    matches = snap.docs.map((doc) => publicProfile(doc.id, doc.data()));
  }

  const results = matches.filter((m) => m && m.uid !== request.auth.uid).slice(0, 10);
  return { results };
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
  const previous = db.collection('privatePhoneIdentifiers').where('uid', '==', uid);
  await db.runTransaction(async (tx) => {
    const existing = await tx.get(ref);
    const stale = await tx.get(previous);
    if (existing.exists && existing.data().uid !== uid) {
      throw new HttpsError('already-exists', 'This mobile number is already linked to another account.');
    }
    // A changed number must stop resolving to this account.
    for (const doc of stale.docs) {
      if (doc.id !== ref.id) tx.delete(doc.ref);
    }
    tx.set(ref, { uid, createdAt: FieldValue.serverTimestamp() });
  });
  return { linked: true };
});

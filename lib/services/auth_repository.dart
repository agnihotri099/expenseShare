import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/app_user.dart';
import 'identifier_functions_client.dart';

/// A user-presentable authentication error.
class AuthFailure implements Exception {
  final String message;
  final String code;
  const AuthFailure(this.message, [this.code = 'unknown']);

  @override
  String toString() => message;
}

abstract class AuthRepository {
  /// Emits the current user on listen and on every sign-in/out or profile reload.
  Stream<AppUser?> userChanges();
  AppUser? get currentUser;

  Future<AppUser> signUp({required String name, required String email, required String password});
  Future<AppUser> signIn({required String email, required String password});

  /// Returns null when the user dismissed the Google account picker.
  Future<AppUser?> signInWithGoogle();

  Future<void> sendPasswordReset(String email);
  Future<void> sendEmailVerification();

  /// Reloads the user from the server and returns the fresh state.
  Future<AppUser?> reloadUser();
  Future<void> signOut();
}

abstract interface class AccountSetupRepository {
  Future<void> claimUsername(String username);
  Future<String?> beginPhoneVerification(String phoneNumber);
  Future<void> confirmPhoneVerification(String verificationId, String smsCode);
}

const googleOnlyMessage = 'This email is registered with Google Sign-In. Please log in using Google.';

AppUser? _toAppUser(User? u) {
  if (u == null) return null;
  final email = u.email ?? '';
  return AppUser(
    uid: u.uid,
    email: email,
    displayName: (u.displayName?.trim().isNotEmpty ?? false) ? u.displayName!.trim() : email.split('@').first,
    photoUrl: u.photoURL,
    emailVerified: u.emailVerified,
    usesPassword: u.providerData.any((p) => p.providerId == 'password'),
    usesGoogle: u.providerData.any((p) => p.providerId == 'google.com'),
    // username and phone are loaded from Firestore in userChanges()
    phone: u.phoneNumber,
  );
}

class FirebaseAuthRepository implements AuthRepository, AccountSetupRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final IdentifierFunctionsClient _identifierFunctions = IdentifierFunctionsClient();
  Future<void>? _googleInit;

  @override
  Stream<AppUser?> userChanges() {
    // Merge Firebase Auth stream with Firestore profile to include username.
    return _auth.userChanges().asyncMap(_withProfile);
  }

  /// Adds Firestore-only profile fields (username, phone) to the auth user so
  /// routing can tell whether onboarding is complete.
  Future<AppUser?> _withProfile(User? u) async {
    final base = _toAppUser(u);
    if (base == null) return null;
    try {
      final snap = await _firestore.collection('users').doc(base.uid).get();
      final d = snap.data();
      return base.copyWith(
        username: d?['username'] as String?,
        phone: d?['phone'] as String? ?? base.phone,
      );
    } catch (_) {
      return base;
    }
  }

  /// Asks the server whether [identifier] may sign in with a password and, for
  /// usernames / phone numbers, which email it belongs to. Google-registered
  /// accounts are rejected with [googleOnlyMessage].
  Future<String?> _resolvePasswordLogin(String identifier, {required bool isEmail}) async {
    try {
      final result = await _identifierFunctions.call(
        'resolveLoginIdentifier',
        {'identifier': identifier.toLowerCase()},
        // E-mail login does not depend on this check (Firebase Auth still validates the password), so don't
        // make people wait long when the Functions host is slow or unreachable.
        timeout: isEmail ? const Duration(milliseconds: 2500) : const Duration(seconds: 8),
      );
      return result['email'] as String?;
    } on IdentifierFunctionException catch (e) {
      if (e.code == 'FAILED_PRECONDITION') throw AuthFailure(e.message, 'google-account');
      // Email login must keep working if the check is unreachable (or the
      // deployed function predates email support and answers
      // INVALID_ARGUMENT); Firebase Auth still rejects a wrong password.
      if (isEmail &&
          // RESOURCE_EXHAUSTED: shared IPs must not lock people out of email
          // login; Firebase Auth applies its own brute-force protection.
          const {'functions-not-deployed', 'timeout', 'UNKNOWN', 'INTERNAL', 'INVALID_ARGUMENT', 'NOT_FOUND', 'RESOURCE_EXHAUSTED'}
              .contains(e.code)) {
        return identifier;
      }
      rethrow;
    } on SocketException {
      if (isEmail) return identifier;
      rethrow;
    } on HttpException {
      if (isEmail) return identifier;
      rethrow;
    }
  }

  @override
  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e), e.code);
    } on GoogleSignInException catch (e) {
      throw AuthFailure(_googleMessage(e), e.code.name);
    } on IdentifierFunctionException catch (e) {
      throw AuthFailure(e.message, e.code);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw AuthFailure(
          'Firestore denied the username transaction. Verify your email, then sign out and back in before retrying.',
          e.code,
        );
      }
      if (e.code == 'unavailable') {
        throw const AuthFailure('No internet connection. Check your network and retry.', 'network-request-failed');
      }
      throw AuthFailure('Could not save your username. Please try again.', e.code);
    } on SocketException {
      throw const AuthFailure('No internet connection. Check your network and retry.', 'network-request-failed');
    } catch (_) {
      throw const AuthFailure('Something went wrong. Please try again.');
    }
  }

  AuthFailure _asFailure(Object error) {
    if (error is AuthFailure) return error;
    if (error is FirebaseAuthException) return AuthFailure(_message(error), error.code);
    if (error is IdentifierFunctionException) return AuthFailure(error.message, error.code);
    return const AuthFailure('Could not verify this mobile number. Please try again.');
  }

  @override
  Future<AppUser> signUp({required String name, required String email, required String password}) =>
      _guard(() async {
        if (name.trim().isEmpty) throw const AuthFailure('Full name is required.', 'invalid-name');
        if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.trim())) {
          throw const AuthFailure('Please enter a valid email address.', 'invalid-email');
        }
        if (password.length < 8 || !RegExp(r'[A-Z]').hasMatch(password) || !RegExp(r'\d').hasMatch(password)) {
          throw const AuthFailure(
            'Password must be at least 8 characters with one uppercase letter and one number.',
            'weak-password',
          );
        }
        final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
        final user = cred.user!;
        await user.updateDisplayName(name.trim());
        try {
          await _sendVerification(user);
        } catch (_) {
          // The account exists; the verification screen offers a resend.
        }
        await user.reload();
        return _toAppUser(_auth.currentUser)!;
      });

  @override
  Future<AppUser> signIn({required String email, required String password}) => _guard(() async {
        final identifier = email.trim();
        final isEmail = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(identifier);
        final resolvedEmail = await _resolvePasswordLogin(identifier, isEmail: isEmail);
        if (resolvedEmail == null || resolvedEmail.isEmpty) {
          throw AuthFailure(identifier.startsWith('+')
              ? 'Mobile number not registered.'
              : 'Username not found. Please check your details.', 'identifier-not-found');
        }
        final cred = await _auth.signInWithEmailAndPassword(email: resolvedEmail, password: password);
        if (!cred.user!.emailVerified) {
          throw const AuthFailure('Please verify your email before logging in.', 'email-not-verified');
        }
        return (await _withProfile(cred.user))!;
      });

  @override
  Future<void> claimUsername(String username) => _guard(() async {
        final user = _auth.currentUser;
        if (user == null) throw const AuthFailure('Please sign in again.', 'no-user');
        await user.reload();
        if (!user.emailVerified) {
          throw const AuthFailure('Please verify your email before choosing a username.', 'email-not-verified');
        }
        await user.getIdToken(true);
        final email = user.email?.trim().toLowerCase();
        if (email == null || email.isEmpty) {
          throw const AuthFailure('Could not read your verified email. Sign in again and retry.', 'missing-email');
        }
        final normalized = username.trim().toLowerCase();
        if (!RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(normalized)) {
          throw const AuthFailure('Use 3–20 letters, numbers, or underscores.', 'invalid-username');
        }

        final usernameRef = _firestore.collection('usernames').doc(normalized);
        final profileRef = _firestore.collection('users').doc(user.uid);
        await _firestore.runTransaction((transaction) async {
          final usernameSnapshot = await transaction.get(usernameRef);
          final profileSnapshot = await transaction.get(profileRef);
          final existingUid = usernameSnapshot.data()?['uid'];
          if (usernameSnapshot.exists && existingUid != user.uid) {
            throw const AuthFailure('That username is already taken. Choose another.', 'username-taken');
          }

          final currentUsername = profileSnapshot.data()?['username'];
          if (currentUsername is String && currentUsername.toLowerCase() != normalized) {
            final oldUsernameRef = _firestore.collection('usernames').doc(currentUsername.toLowerCase());
            final oldUsernameSnapshot = await transaction.get(oldUsernameRef);
            if (oldUsernameSnapshot.data()?['uid'] == user.uid) {
              transaction.delete(oldUsernameRef);
            }
          }

          transaction.set(usernameRef, {
            'uid': user.uid,
            'createdAt': FieldValue.serverTimestamp(),
          });
          transaction.set(profileRef, {
            'emailVerified': true,
            if (!profileSnapshot.exists) ...{
              'email': email,
              'displayName': user.displayName?.trim().isNotEmpty == true
                  ? user.displayName!.trim()
                  : email.split('@').first,
              'status': 'active',
              'schemaVersion': 1,
              'createdAt': FieldValue.serverTimestamp(),
            },
            'username': normalized,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        });
      });

  @override
  Future<String?> beginPhoneVerification(String phoneNumber) async {
    final user = _auth.currentUser;
    if (user == null) throw const AuthFailure('Please sign in again.', 'no-user');
    final completer = Completer<String?>();
    Timer? codeSentTimer;
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (credential) async {
          codeSentTimer?.cancel();
          try {
            await _applyPhoneCredential(user, credential);
            if (!completer.isCompleted) completer.complete(null);
          } catch (e) {
            if (!completer.isCompleted) completer.completeError(_asFailure(e));
          }
        },
        verificationFailed: (e) {
          if (!completer.isCompleted) completer.completeError(AuthFailure(_message(e), e.code));
        },
        codeSent: (verificationId, _) {
          codeSentTimer = Timer(const Duration(milliseconds: 500), () {
            if (!completer.isCompleted) completer.complete(verificationId);
          });
        },
        codeAutoRetrievalTimeout: (verificationId) {
          codeSentTimer?.cancel();
          if (!completer.isCompleted) completer.complete(verificationId);
        },
        timeout: const Duration(seconds: 60),
      );
      return await completer.future;
    } on AuthFailure {
      codeSentTimer?.cancel();
      rethrow;
    } on FirebaseAuthException catch (e) {
      codeSentTimer?.cancel();
      throw AuthFailure(_message(e), e.code);
    } catch (e) {
      codeSentTimer?.cancel();
      throw _asFailure(e);
    }
  }

  @override
  Future<void> confirmPhoneVerification(String verificationId, String smsCode) => _guard(() async {
        final user = _auth.currentUser;
        if (user == null) throw const AuthFailure('Please sign in again.', 'no-user');
        final credential = PhoneAuthProvider.credential(verificationId: verificationId, smsCode: smsCode);
        await _applyPhoneCredential(user, credential);
      });

  /// Links a first phone number, or replaces an existing one (linking a second
  /// phone provider fails with `provider-already-linked`), then refreshes the
  /// server-side phone → account mapping.
  Future<void> _applyPhoneCredential(User user, PhoneAuthCredential credential) async {
    if (user.providerData.any((p) => p.providerId == 'phone')) {
      await user.updatePhoneNumber(credential);
    } else {
      await user.linkWithCredential(credential);
    }
    await user.reload();
    await _identifierFunctions.call('registerPhoneIdentifier', {}, idToken: await user.getIdToken(true));
  }

  @override
  Future<AppUser?> signInWithGoogle() => _guard(() async {
        _googleInit ??= GoogleSignIn.instance.initialize();
        await _googleInit;
        if (!GoogleSignIn.instance.supportsAuthenticate()) {
          throw const AuthFailure('Google sign-in is not supported on this device.');
        }
        final GoogleSignInAccount account;
        try {
          account = await GoogleSignIn.instance.authenticate();
        } on GoogleSignInException catch (e) {
          if (e.code == GoogleSignInExceptionCode.canceled) return null;
          rethrow;
        }
        final idToken = account.authentication.idToken;
        if (idToken == null) throw const AuthFailure('Google did not return a valid sign-in token.');
        final cred = await _auth.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
        return (await _withProfile(cred.user))!;
      });

  @override
  Future<void> sendPasswordReset(String email) => _guard(() async {
        final normalized = email.trim().toLowerCase();
        // Google-registered accounts must never gain a local password.
        if (_auth.currentUser?.email?.toLowerCase() == normalized && (_toAppUser(_auth.currentUser)?.isGoogleOnly ?? false)) {
          throw const AuthFailure(googleOnlyMessage, 'google-account');
        }
        // Preferred path: our own email with a button (sent by a Cloud Function).
        try {
          await _identifierFunctions.call('sendPasswordResetEmail', {'email': normalized}, timeout: _mailTimeout);
          return;
        } on IdentifierFunctionException catch (e) {
          if (e.code == 'FAILED_PRECONDITION') throw AuthFailure(e.message, 'google-account');
          // Rate limits / bad input are real answers; anything else means the
          // branded sender is not available, so use the built-in email below.
          if (!_mailFunctionUnavailable.contains(e.code)) rethrow;
        } on SocketException {
          throw const AuthFailure('No internet connection. Check your network and retry.', 'network-request-failed');
        }
        await _sendBuiltInPasswordReset(normalized);
      });

  /// Fallback: Firebase's own (plain link) reset email. Still gated by the
  /// Google-account check, and fails closed if that check cannot run.
  Future<void> _sendBuiltInPasswordReset(String normalized) async {
    try {
      await _identifierFunctions.call('checkPasswordResetAllowed', {'email': normalized});
    } on IdentifierFunctionException catch (e) {
      if (e.code == 'FAILED_PRECONDITION') throw AuthFailure(e.message, 'google-account');
      // Fail closed: if the Google-account check could not run, do NOT
      // send a reset link (it would let Google accounts gain a password).
      if (const {'functions-not-deployed', 'UNKNOWN', 'INTERNAL', 'NOT_FOUND', 'UNAVAILABLE'}.contains(e.code)) {
        throw const AuthFailure('Password reset is unavailable right now. Please try again later.', 'reset-check-unavailable');
      }
      rethrow;
    } on SocketException {
      throw const AuthFailure('No internet connection. Check your network and retry.', 'network-request-failed');
    }
    try {
      await _auth.sendPasswordResetEmail(email: normalized);
    } on FirebaseAuthException catch (e) {
      // Do not reveal whether an account exists for this email.
      if (e.code == 'user-not-found') return;
      rethrow;
    }
  }

  static const _mailTimeout = Duration(seconds: 20);
  static const _mailFunctionUnavailable = {'functions-not-deployed', 'timeout', 'UNKNOWN', 'INTERNAL', 'NOT_FOUND', 'UNAVAILABLE'};

  /// Verification email: our branded one with a button, else Firebase's built-in.
  Future<void> _sendVerification(User user) async {
    try {
      await _identifierFunctions.call('sendVerificationEmail', {}, idToken: await user.getIdToken(), timeout: _mailTimeout);
      return;
    } on IdentifierFunctionException catch (e) {
      if (!_mailFunctionUnavailable.contains(e.code)) rethrow;
    } on SocketException {
      // fall through: the built-in call below reports the network error itself
    }
    await user.sendEmailVerification();
  }

  @override
  Future<void> sendEmailVerification() => _guard(() async {
        final user = _auth.currentUser;
        if (user == null) throw const AuthFailure('Please sign in again.', 'no-user');
        await _sendVerification(user);
      });

  @override
  Future<AppUser?> reloadUser() => _guard(() async {
        await _auth.currentUser?.reload();
        return _withProfile(_auth.currentUser);
      });

  @override
  Future<void> signOut() => _guard(() async {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {
          // Not signed in with Google, or plugin not initialised.
        }
        await _auth.signOut();
      });

  String _message(FirebaseAuthException e) => switch (e.code) {
        'invalid-email' => 'Please enter a valid email address.',
        'user-disabled' => 'Your account has been suspended.',
        'user-not-found' => 'Account not found. Please check your details or sign up.',
        'wrong-password' || 'invalid-credential' => 'Incorrect password. Try again or reset your password.',
        'email-already-in-use' => 'Email already registered. Try logging in.',
        'weak-password' => 'Password must be at least 8 characters with one uppercase letter and one number.',
        'invalid-verification-code' || 'session-expired' => 'Verification code is invalid or expired. Request a new code.',
        'credential-already-in-use' || 'phone-number-already-exists' => 'This mobile number is already linked to another account.',
        'too-many-requests' => 'Too many attempts. Please wait a moment and try again.',
        'network-request-failed' => 'No internet connection. Check your network and retry.',
        'operation-not-allowed' => 'This sign-in method is not enabled yet.',
        'account-exists-with-different-credential' => 'This email is registered with a different sign-in method.',
        'requires-recent-login' => 'Please sign in again to continue.',
        _ => 'Authentication failed. Please try again.',
      };

  String _googleMessage(GoogleSignInException e) => switch (e.code) {
        GoogleSignInExceptionCode.canceled => 'Sign-in was cancelled.',
        GoogleSignInExceptionCode.uiUnavailable => 'Google sign-in is unavailable right now.',
        GoogleSignInExceptionCode.interrupted => 'Sign-in was interrupted. Please try again.',
        _ => 'Google sign-in failed. Check your connection and Firebase SHA-1 setup.',
      };
}

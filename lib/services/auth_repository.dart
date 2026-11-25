import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/app_user.dart';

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
  );
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;
  Future<void>? _googleInit;

  @override
  Stream<AppUser?> userChanges() => _auth.userChanges().map(_toAppUser);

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
    } catch (_) {
      throw const AuthFailure('Something went wrong. Please try again.');
    }
  }

  @override
  Future<AppUser> signUp({required String name, required String email, required String password}) =>
      _guard(() async {
        final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
        final user = cred.user!;
        await user.updateDisplayName(name.trim());
        try {
          await user.sendEmailVerification();
        } catch (_) {
          // The account exists; the verification screen offers a resend.
        }
        await user.reload();
        return _toAppUser(_auth.currentUser)!;
      });

  @override
  Future<AppUser> signIn({required String email, required String password}) => _guard(() async {
        final cred = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
        return _toAppUser(cred.user)!;
      });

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
        return _toAppUser(cred.user)!;
      });

  @override
  Future<void> sendPasswordReset(String email) => _guard(() async {
        try {
          await _auth.sendPasswordResetEmail(email: email.trim());
        } on FirebaseAuthException catch (e) {
          // Do not reveal whether an account exists for this email.
          if (e.code == 'user-not-found') return;
          rethrow;
        }
      });

  @override
  Future<void> sendEmailVerification() => _guard(() async {
        final user = _auth.currentUser;
        if (user == null) throw const AuthFailure('Please sign in again.', 'no-user');
        await user.sendEmailVerification();
      });

  @override
  Future<AppUser?> reloadUser() => _guard(() async {
        await _auth.currentUser?.reload();
        return _toAppUser(_auth.currentUser);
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
        'invalid-email' => 'That email address looks invalid.',
        'user-disabled' => 'This account has been disabled. Contact support.',
        'user-not-found' || 'wrong-password' || 'invalid-credential' => 'Incorrect email or password.',
        'email-already-in-use' => 'An account already exists for this email. Try signing in.',
        'weak-password' => 'Choose a stronger password (8+ characters).',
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

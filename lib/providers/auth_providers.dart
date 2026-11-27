import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/app_user.dart';
import '../services/auth_repository.dart';
import '../services/user_profile_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) => FirebaseAuthRepository());
final userProfileRepositoryProvider =
    Provider<UserProfileRepository>((ref) => FirestoreUserProfileRepository());

/// Single source of truth for "who is signed in". Firebase restores the session on app restart.
final authStateProvider = StreamProvider<AppUser?>((ref) => ref.watch(authRepositoryProvider).userChanges());

final currentUserProvider = Provider<AppUser?>((ref) => ref.watch(authStateProvider).value);

enum AuthAction { signIn, signUp, google, reset, resendVerification, signOut }

class AuthUiState {
  final AuthAction? busy;
  const AuthUiState([this.busy]);
  bool get isBusy => busy != null;
}

/// Result of an auth action: either success or a presentable message.
class AuthResult {
  final AppUser? user;
  final String? error;
  final bool cancelled;
  const AuthResult({this.user, this.error, this.cancelled = false});
  bool get ok => error == null && !cancelled;
}

/// Runs auth actions one at a time; calls made while busy are ignored (no duplicate submissions).
class AuthController extends Notifier<AuthUiState> {
  @override
  AuthUiState build() => const AuthUiState();

  AuthRepository get _auth => ref.read(authRepositoryProvider);

  Future<AuthResult> _run(AuthAction action, Future<AppUser?> Function() body,
      {bool syncProfile = false, bool requireActiveAccount = false}) async {
    if (state.isBusy) return const AuthResult(cancelled: true);
    state = AuthUiState(action);
    try {
      final user = await body();
      if (user == null) return const AuthResult(cancelled: true);
      if (syncProfile) {
        // Profile sync and the suspended-account check are independent reads: run them concurrently.
        final profiles = ref.read(userProfileRepositoryProvider);
        final checkActive = requireActiveAccount && profiles is OnboardingProfileRepository;
        final sync = _syncProfile(user);
        final active = checkActive ? (profiles as OnboardingProfileRepository).isAccountActive(user.uid) : Future.value(true);
        await sync;
        if (!await active) {
          await _auth.signOut();
          return const AuthResult(error: 'Your account has been suspended.');
        }
      }
      return AuthResult(user: user);
    } on AuthFailure catch (e) {
      return AuthResult(error: e.message);
    } catch (_) {
      return const AuthResult(error: 'Could not check your account status. Check your connection and try again.');
    } finally {
      state = const AuthUiState();
    }
  }

  /// Runs an action that returns nothing; success is reported as an ok result.
  Future<AuthResult> _runVoid(AuthAction action, Future<void> Function() body) async {
    if (state.isBusy) return const AuthResult(cancelled: true);
    state = AuthUiState(action);
    try {
      await body();
      return const AuthResult();
    } on AuthFailure catch (e) {
      return AuthResult(error: e.message);
    } finally {
      state = const AuthUiState();
    }
  }

  /// Profile sync must not block or fail an otherwise successful sign-in.
  Future<void> _syncProfile(AppUser user) async {
    try {
      await ref.read(userProfileRepositoryProvider).ensureProfile(user);
    } catch (_) {}
  }

  Future<AuthResult> signUp(String name, String email, String password) => _run(
      AuthAction.signUp, () => _auth.signUp(name: name, email: email, password: password),
      syncProfile: true);

  Future<AuthResult> signIn(String email, String password) =>
      _run(AuthAction.signIn, () => _auth.signIn(email: email, password: password), syncProfile: true, requireActiveAccount: true);

  Future<AuthResult> signInWithGoogle() => _run(AuthAction.google, _auth.signInWithGoogle, syncProfile: true, requireActiveAccount: true);

  Future<AuthResult> sendPasswordReset(String email) =>
      _runVoid(AuthAction.reset, () => _auth.sendPasswordReset(email));

  Future<AuthResult> resendVerification() =>
      _runVoid(AuthAction.resendVerification, _auth.sendEmailVerification);

  Future<AuthResult> signOut() => _runVoid(AuthAction.signOut, _auth.signOut);

  /// Re-reads the user from Firebase and mirrors emailVerified into the profile.
  Future<AppUser?> refreshVerification() async {
    final user = await _auth.reloadUser();
    if (user != null && user.emailVerified) await _syncProfile(user);
    return user;
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthUiState>(AuthController.new);

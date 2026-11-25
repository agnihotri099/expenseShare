/// App-level view of the signed-in Firebase user (no credentials are kept).
class AppUser {
  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;
  final bool emailVerified;
  final bool usesPassword;

  const AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
    required this.emailVerified,
    required this.usesPassword,
  });

  /// Password accounts must verify their email; Google accounts are already verified.
  bool get needsVerification => usesPassword && !emailVerified;
}

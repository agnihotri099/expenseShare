/// App-level view of the signed-in Firebase user (no credentials are kept).
class AppUser {
  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;
  final bool emailVerified;
  final bool usesPassword;
  /// True when the account has a linked Google (google.com) provider.
  final bool usesGoogle;
  /// Chosen unique handle (e.g. "alex_smith"). Null until set during profile setup.
  final String? username;
  /// Verified E.164 phone number (e.g. "+14155552671"). Null until verified.
  final String? phone;

  const AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
    required this.emailVerified,
    required this.usesPassword,
    this.usesGoogle = false,
    this.username,
    this.phone,
  });

  /// Password accounts must verify their email; Google accounts are already verified.
  bool get needsVerification => usesPassword && !emailVerified;

  /// Registered through Google OAuth with no local password. These accounts
  /// may only sign in with Google and can never set or reset a password.
  bool get isGoogleOnly => usesGoogle && !usesPassword;

  /// Onboarding is complete once a unique username has been claimed.
  bool get hasUsername => username != null && username!.isNotEmpty;

  /// Returns a copy with updated fields.
  AppUser copyWith({
    String? username,
    String? phone,
    String? displayName,
    String? photoUrl,
    bool? emailVerified,
  }) => AppUser(
    uid: uid,
    email: email,
    displayName: displayName ?? this.displayName,
    photoUrl: photoUrl ?? this.photoUrl,
    emailVerified: emailVerified ?? this.emailVerified,
    usesPassword: usesPassword,
    usesGoogle: usesGoogle,
    username: username ?? this.username,
    phone: phone ?? this.phone,
  );
}

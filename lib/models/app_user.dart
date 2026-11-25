/// App-level view of the signed-in Firebase user (no credentials are kept).
class AppUser {
  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;
  final bool emailVerified;
  final bool usesPassword;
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
    this.username,
    this.phone,
  });

  /// Password accounts must verify their email; Google accounts are already verified.
  bool get needsVerification => usesPassword && !emailVerified;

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
    username: username ?? this.username,
    phone: phone ?? this.phone,
  );
}

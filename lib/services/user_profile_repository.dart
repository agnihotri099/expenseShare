import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_user.dart';

abstract class UserProfileRepository {
  /// Creates `users/{uid}` on first sign-in, otherwise refreshes mutable auth-derived fields.
  Future<void> ensureProfile(AppUser user);
}

abstract interface class OnboardingProfileRepository {
  Future<bool> hasUsername(String uid);
  Future<bool> isAccountActive(String uid);
}

/// Stores profile data only; credentials never leave Firebase Authentication.
class FirestoreUserProfileRepository implements UserProfileRepository, OnboardingProfileRepository {
  FirestoreUserProfileRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Future<bool> hasUsername(String uid) async {
    final snapshot = await _db.collection('users').doc(uid).get();
    final username = snapshot.data()?['username'];
    return username is String && username.isNotEmpty;
  }

  @override
  Future<bool> isAccountActive(String uid) async {
    final snapshot = await _db.collection('users').doc(uid).get();
    return snapshot.data()?['status'] != 'suspended';
  }

  @override
  Future<void> ensureProfile(AppUser user) async {
    final ref = _db.collection('users').doc(user.uid);
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({
        'email': user.email.toLowerCase(),
        'emailVerified': user.emailVerified,
        'displayName': user.displayName,
        if (user.photoUrl != null) 'photoUrl': user.photoUrl,
        'defaultCurrency': 'USD',
        'locale': PlatformDispatcher.instance.locale.toLanguageTag(),
        'timezone': DateTime.now().timeZoneName,
        'notificationPrefs': {'push': true, 'email': false, 'reminders': true},
        'status': 'active',
        'schemaVersion': 1,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else if (snap.data()?['emailVerified'] != user.emailVerified) {
      await ref.update({'emailVerified': user.emailVerified, 'updatedAt': FieldValue.serverTimestamp()});
    }
  }
}

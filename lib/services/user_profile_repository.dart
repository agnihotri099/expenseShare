import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_user.dart';

abstract class UserProfileRepository {
  /// Creates `users/{uid}` on first sign-in, otherwise refreshes mutable auth-derived fields.
  Future<void> ensureProfile(AppUser user);
}

/// Stores profile data only; credentials never leave Firebase Authentication.
class FirestoreUserProfileRepository implements UserProfileRepository {
  FirestoreUserProfileRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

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

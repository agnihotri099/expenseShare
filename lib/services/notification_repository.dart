import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/firestore_models.dart';

/// Notifications are fan-out-on-write: whichever client performs an action
/// (adding an expense, settling up, etc.) writes a notification doc directly
/// into the affected user's `notifications/{uid}/items` subcollection. There
/// is no Cloud Function relaying these, so delivery relies on the acting
/// client being online; see security rules for the constraints this needs.
class NotificationRepository {
  NotificationRepository({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _items(String uid) => _db.collection('notifications').doc(uid).collection('items');

  Stream<List<NotificationDoc>> watchMyNotifications(String uid) {
    return _items(uid).orderBy('createdAt', descending: true).snapshots().map(
          (s) => s.docs.map(NotificationDoc.fromDoc).toList(),
        );
  }

  Future<void> send({
    required String toUid,
    required String actorUid,
    required String type,
    required String title,
    required String body,
    String? requestId,
    String? actorName,
    String? actorEmail,
  }) async {
    await _items(toUid).add({
      'title': title,
      'body': body,
      'type': type,
      'read': false,
      'actorUid': actorUid,
      if (requestId != null) 'requestId': requestId,
      if (actorName != null) 'actorName': actorName,
      if (actorEmail != null) 'actorEmail': actorEmail,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markRead(String uid, String id) async {
    await _items(uid).doc(id).update({'read': true});
  }

  Future<void> clearAll(String uid) async {
    final docs = await _items(uid).get();
    final batch = _db.batch();
    for (final d in docs.docs) {
      batch.delete(d.reference);
    }
    await batch.commit();
  }
}

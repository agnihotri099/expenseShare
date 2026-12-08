import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/firestore_models.dart';

/// A notification to deliver to [toUid] about the event [entityId] (an expense, settlement or friendship doc).
///
/// Security rules only accept a notification that points at a real event involving both people, and its document id
/// is `<type>_<entityId>`: one event produces at most one notification and a stranger cannot flood an inbox.
class NotificationInput {
  const NotificationInput({
    required this.toUid,
    required this.actorUid,
    required this.type,
    required this.entityId,
    required this.title,
    required this.body,
    this.actorName,
    this.actorEmail,
  });
  final String toUid, actorUid, type, entityId, title, body;
  final String? actorName, actorEmail;

  /// Types: 'expense' (entity = expense), 'settle' (settlement), 'friend_request' / 'friend' (friendship request doc).
  String get docId => '${type}_$entityId';

  Map<String, dynamic> toMap() => {
        'title': title,
        'body': body,
        'type': type,
        'read': false,
        'actorUid': actorUid,
        'entityId': entityId,
        // Kept for the existing friend-request UI, which keys requests by this field.
        if (type == 'friend_request') 'requestId': entityId,
        if (actorName != null) 'actorName': actorName,
        if (actorEmail != null) 'actorEmail': actorEmail,
        'createdAt': FieldValue.serverTimestamp(),
      };
}

/// Notifications are fan-out-on-write: whichever client performs an action writes a notification doc into the
/// affected user's `notifications/{uid}/items` subcollection. Writes are batched (and chunked) so an action with
/// many recipients costs a handful of round-trips instead of one per person.
class NotificationRepository {
  NotificationRepository({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  /// Notifications per batch. Each one costs one `getAfter` in the security rules, whose per-request access-call
  /// budget is small, so batches stay well under it.
  static const chunkSize = 8;

  CollectionReference<Map<String, dynamic>> _items(String uid) => _db.collection('notifications').doc(uid).collection('items');

  DocumentReference<Map<String, dynamic>> ref(NotificationInput n) => _items(n.toUid).doc(n.docId);

  Stream<List<NotificationDoc>> watchMyNotifications(String uid) {
    return _items(uid).orderBy('createdAt', descending: true).snapshots().map(
          (s) => s.docs.map(NotificationDoc.fromDoc).toList(),
        );
  }

  /// Adds [n] to an existing [batch] (so it commits atomically with the event it describes).
  void stage(WriteBatch batch, NotificationInput n) => batch.set(ref(n), n.toMap());

  /// Sends several notifications for events that ALREADY exist, in parallel chunked batches.
  /// Returns the number of notifications that could not be delivered (never throws: delivery is best-effort).
  Future<int> sendAll(List<NotificationInput> all) async {
    var failed = 0;
    final jobs = <Future<void>>[];
    for (var i = 0; i < all.length; i += chunkSize) {
      final batch = _db.batch();
      final chunk = all.sublist(i, i + chunkSize > all.length ? all.length : i + chunkSize);
      for (final n in chunk) {
        stage(batch, n);
      }
      jobs.add(batch.commit().catchError((_) {
        failed += chunk.length;
      }));
    }
    await Future.wait(jobs);
    return failed;
  }

  Future<void> markRead(String uid, String id) async {
    await _items(uid).doc(id).update({'read': true});
  }

  /// Deletes every notification, in chunks (a single commit must not grow without bound).
  Future<void> clearAll(String uid) async {
    final docs = (await _items(uid).get()).docs;
    const chunk = 400;
    final jobs = <Future<void>>[];
    for (var i = 0; i < docs.length; i += chunk) {
      final batch = _db.batch();
      for (final d in docs.skip(i).take(chunk)) {
        batch.delete(d.reference);
      }
      jobs.add(batch.commit());
    }
    await Future.wait(jobs);
  }
}

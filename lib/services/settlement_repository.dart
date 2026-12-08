import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/firestore_models.dart';
import 'notification_repository.dart';

class SettlementRepository {
  SettlementRepository({FirebaseFirestore? firestore, NotificationRepository? notifications})
      : _db = firestore ?? FirebaseFirestore.instance,
        _notifications = notifications ?? NotificationRepository();
  final FirebaseFirestore _db;
  final NotificationRepository _notifications;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('settlements');

  Stream<List<SettlementDoc>> watchMySettlements(String uid) {
    return _col.where('memberIds', arrayContains: uid).orderBy('createdAt', descending: true).snapshots().map(
          (s) => s.docs.map(SettlementDoc.fromDoc).toList(),
        );
  }

  Stream<List<SettlementDoc>> watchGroupSettlements(String groupId) {
    return _col.where('groupId', isEqualTo: groupId).orderBy('createdAt', descending: true).snapshots().map(
          (s) => s.docs.map(SettlementDoc.fromDoc).toList(),
        );
  }

  /// Records that [fromUid] (the signed-in payer) paid [toUid]. Only the payer can record a payment (security rules).
  /// The payment and its notification commit atomically in one round-trip.
  Future<void> recordSettlement({
    String? groupId,
    required String fromUid,
    required String fromName,
    required String toUid,
    required String toName,
    required double amount,
  }) async {
    final ref = _col.doc();
    final batch = _db.batch()
      ..set(ref, {
        'groupId': groupId,
        'fromUid': fromUid,
        'fromName': fromName,
        'toUid': toUid,
        'toName': toName,
        'amount': amount,
        'memberIds': [fromUid, toUid],
        'createdAt': FieldValue.serverTimestamp(),
      });
    _notifications.stage(
        batch,
        NotificationInput(
            toUid: toUid, actorUid: fromUid, type: 'settle', entityId: ref.id, title: 'Payment received', body: '$fromName settled up with you'));
    await batch.commit();
  }
}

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

  Future<void> recordSettlement({
    String? groupId,
    required String fromUid,
    required String fromName,
    required String toUid,
    required String toName,
    required double amount,
  }) async {
    await _col.add({
      'groupId': groupId,
      'fromUid': fromUid,
      'fromName': fromName,
      'toUid': toUid,
      'toName': toName,
      'amount': amount,
      'memberIds': [fromUid, toUid],
      'createdAt': FieldValue.serverTimestamp(),
    });
    await _notifications.send(
      toUid: toUid,
      actorUid: fromUid,
      type: 'settle',
      title: 'Payment received',
      body: '$fromName settled up with you',
    );
  }
}

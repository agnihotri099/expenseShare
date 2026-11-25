import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/firestore_models.dart';
import 'notification_repository.dart';

class ExpenseRepository {
  ExpenseRepository({FirebaseFirestore? firestore, NotificationRepository? notifications})
      : _db = firestore ?? FirebaseFirestore.instance,
        _notifications = notifications ?? NotificationRepository();
  final FirebaseFirestore _db;
  final NotificationRepository _notifications;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('expenses');

  /// All non-deleted expenses the user is involved in (as payer or
  /// participant), newest first.
  Stream<List<ExpenseDoc>> watchMyExpenses(String uid) {
    return _col.where('memberIds', arrayContains: uid).orderBy('createdAt', descending: true).snapshots().map(
          (s) => s.docs.map(ExpenseDoc.fromDoc).where((e) => !e.deleted).toList(),
        );
  }

  Stream<List<ExpenseDoc>> watchGroupExpenses(String groupId) {
    return _col.where('groupId', isEqualTo: groupId).orderBy('createdAt', descending: true).snapshots().map(
          (s) => s.docs.map(ExpenseDoc.fromDoc).where((e) => !e.deleted).toList(),
        );
  }

  Future<String> createExpense({
    required String? groupId,
    required String groupName,
    required String description,
    required String category,
    required double amount,
    required String splitType,
    required List<ExpensePayer> payers,
    required List<ExpenseParticipant> participants,
    required String createdBy,
  }) async {
    final memberIds = {...payers.map((p) => p.uid), ...participants.map((p) => p.uid)}.toList();
    final doc = await _col.add({
      'groupId': groupId,
      'groupName': groupName,
      'description': description.trim(),
      'category': category,
      'amount': amount,
      'splitType': splitType,
      'payers': payers.map((p) => p.toMap()).toList(),
      'participants': participants.map((p) => p.toMap()).toList(),
      'memberIds': memberIds,
      'createdBy': createdBy,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'deleted': false,
    });
    final payerNames = payers.map((p) => p.name).join(', ');
    for (final uid in memberIds) {
      if (uid == createdBy) continue;
      await _notifications.send(
        toUid: uid,
        actorUid: createdBy,
        type: 'expense',
        title: 'New expense added',
        body: '$payerNames added "$description" ${groupId != null ? 'in $groupName' : ''}'.trim(),
      );
    }
    return doc.id;
  }

  Future<void> updateExpense({
    required String id,
    required String description,
    required String category,
    required double amount,
    required String splitType,
    required List<ExpensePayer> payers,
    required List<ExpenseParticipant> participants,
  }) async {
    final memberIds = {...payers.map((p) => p.uid), ...participants.map((p) => p.uid)}.toList();
    await _col.doc(id).update({
      'description': description.trim(),
      'category': category,
      'amount': amount,
      'splitType': splitType,
      'payers': payers.map((p) => p.toMap()).toList(),
      'participants': participants.map((p) => p.toMap()).toList(),
      'memberIds': memberIds,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<ExpenseDoc?> watchExpense(String id) {
    return _col.doc(id).snapshots().map((d) => d.exists ? ExpenseDoc.fromDoc(d) : null);
  }

  Future<void> softDelete(String id) async {
    await _col.doc(id).update({'deleted': true, 'updatedAt': FieldValue.serverTimestamp()});
  }
}

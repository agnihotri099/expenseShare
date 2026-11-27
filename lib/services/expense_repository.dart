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

  /// Every non-deleted expense of a group, including ones the caller is not part of (security rules allow all
  /// members of the group to read its expenses).
  Stream<List<ExpenseDoc>> watchGroupExpenses(String groupId) {
    return _col.where('groupId', isEqualTo: groupId).orderBy('createdAt', descending: true).snapshots().map(
          (s) => s.docs.map(ExpenseDoc.fromDoc).where((e) => !e.deleted).toList(),
        );
  }

  /// Creates the expense and notifies everyone else involved.
  ///
  /// The expense and the first notifications commit atomically in one batch; any remaining notifications go out in
  /// parallel batches. This replaces one sequential round-trip per participant (a 100-person expense used to need
  /// ~100 awaited writes). Notification delivery is best-effort once the expense itself is saved.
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
    final ref = _col.doc();
    final payerNames = payers.map((p) => p.name).join(', ');
    final body = '$payerNames added "${description.trim()}" ${groupId != null ? 'in $groupName' : ''}'.trim();
    final notes = [
      for (final uid in memberIds)
        if (uid != createdBy)
          NotificationInput(
              toUid: uid, actorUid: createdBy, type: 'expense', entityId: ref.id, title: 'New expense added', body: body.length > 300 ? body.substring(0, 300) : body),
    ];
    final first = _db.batch()
      ..set(ref, {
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
    final head = notes.take(NotificationRepository.chunkSize).toList();
    for (final n in head) {
      _notifications.stage(first, n);
    }
    await first.commit();
    final rest = notes.skip(head.length).toList();
    if (rest.isNotEmpty) await _notifications.sendAll(rest);
    return ref.id;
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

  /// Only the creator may delete (enforced by security rules).
  Future<void> softDelete(String id) async {
    await _col.doc(id).update({'deleted': true, 'updatedAt': FieldValue.serverTimestamp()});
  }
}

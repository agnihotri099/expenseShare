import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/firestore_models.dart';

class GroupRepository {
  GroupRepository({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  /// Security rules accept at most this many members (creator included) per write, and only friends of the creator.
  static const maxMembersPerWrite = 9;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('groups');

  Stream<List<GroupDoc>> watchGroups(String uid) {
    return _col.where('memberIds', arrayContains: uid).snapshots().map(
          (s) => s.docs.map(GroupDoc.fromDoc).toList(),
        );
  }

  Future<String> createGroup({
    required String name,
    required String type,
    required String createdBy,
    required Map<String, GroupMemberInfo> memberInfo,
    String? currency,
  }) async {
    // Creator first: security rules verify every OTHER member is the creator's friend.
    final memberIds = [createdBy, ...memberInfo.keys.where((k) => k != createdBy)];
    final doc = await _col.add({
      'name': name.trim(),
      'type': type,
      'memberIds': memberIds,
      'memberInfo': memberInfo.map((k, v) => MapEntry(k, v.toMap())),
      'createdBy': createdBy,
      if (currency != null) 'currency': currency,
      'createdAt': FieldValue.serverTimestamp(),
      'archived': false,
    });
    return doc.id;
  }

  /// Leaves the group (any member may; removing someone else is reserved for the group admin by security rules).
  Future<void> removeMember({required String groupId, required String uid}) {
    return _col.doc(groupId).update({
      'memberIds': FieldValue.arrayRemove([uid]),
      'memberInfo.$uid': FieldValue.delete(),
    });
  }
}

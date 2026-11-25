import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/firestore_models.dart';

class GroupRepository {
  GroupRepository({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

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
  }) async {
    final memberIds = memberInfo.keys.toList();
    final doc = await _col.add({
      'name': name.trim(),
      'type': type,
      'memberIds': memberIds,
      'memberInfo': memberInfo.map((k, v) => MapEntry(k, v.toMap())),
      'createdBy': createdBy,
      'createdAt': FieldValue.serverTimestamp(),
      'archived': false,
    });
    return doc.id;
  }
}

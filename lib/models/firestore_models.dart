import 'package:cloud_firestore/cloud_firestore.dart';

/// A friendship between the signed-in user and another person.
///
/// `memberUids` always contains every uid that should be able to read this
/// doc: both uids once linked, or just the owner while pending (invited by
/// email but not yet a registered user).
class FriendshipDoc {
  final String id;
  final String ownerUid;
  final String? friendUid; // null while pending (invited, not registered)
  final String friendName;
  final String friendEmail;
  /// Raw status string: 'active' | 'requested' | 'pending'
  final String status;
  final DateTime createdAt;

  const FriendshipDoc({
    required this.id,
    required this.ownerUid,
    required this.friendUid,
    required this.friendName,
    required this.friendEmail,
    required this.status,
    required this.createdAt,
  });

  /// True when the recipient has not yet registered (email-only invite).
  bool get pending => status == 'pending';

  /// True when both sides have linked — the only state shown in the friends list.
  bool get isActive => status == 'active';

  /// True when a request has been sent but not yet accepted.
  bool get isRequested => status == 'requested';

  /// The other person's id to key balances by. For pending friends (no
  /// account yet) we key by the friendship doc id instead.
  String get otherId => friendUid ?? id;

  factory FriendshipDoc.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return FriendshipDoc(
      id: doc.id,
      ownerUid: d['ownerUid'] as String,
      friendUid: d['friendUid'] as String?,
      friendName: d['friendName'] as String? ?? '',
      friendEmail: d['friendEmail'] as String? ?? '',
      status: d['status'] as String? ?? 'pending',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class GroupMemberInfo {
  final String name;
  final String email;
  const GroupMemberInfo(this.name, this.email);

  factory GroupMemberInfo.fromMap(Map<String, dynamic> m) =>
      GroupMemberInfo(m['name'] as String? ?? '', m['email'] as String? ?? '');

  Map<String, dynamic> toMap() => {'name': name, 'email': email};
}

class GroupDoc {
  final String id;
  final String name;
  final String type;
  final List<String> memberIds;
  final Map<String, GroupMemberInfo> memberInfo;
  final String createdBy;
  final DateTime createdAt;
  /// ISO code chosen when the group was created (immutable). Null for groups
  /// created before per-group currency: those use the member's primary currency.
  final String? currency;

  const GroupDoc({
    required this.id,
    required this.name,
    required this.type,
    required this.memberIds,
    required this.memberInfo,
    required this.createdBy,
    required this.createdAt,
    this.currency,
  });

  factory GroupDoc.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    final rawInfo = (d['memberInfo'] as Map?)?.cast<String, dynamic>() ?? {};
    return GroupDoc(
      id: doc.id,
      name: d['name'] as String? ?? '',
      type: d['type'] as String? ?? 'Other',
      memberIds: (d['memberIds'] as List?)?.cast<String>() ?? const [],
      memberInfo: rawInfo.map((k, v) => MapEntry(k, GroupMemberInfo.fromMap((v as Map).cast<String, dynamic>()))),
      createdBy: d['createdBy'] as String? ?? '',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      currency: d['currency'] as String?,
    );
  }
}

class ExpensePayer {
  final String uid;
  final String name;
  final double amount;
  const ExpensePayer(this.uid, this.name, this.amount);

  factory ExpensePayer.fromMap(Map<String, dynamic> m) =>
      ExpensePayer(m['uid'] as String, m['name'] as String? ?? '', (m['amount'] as num).toDouble());

  Map<String, dynamic> toMap() => {'uid': uid, 'name': name, 'amount': amount};
}

class ExpenseParticipant {
  final String uid;
  final String name;
  final double share;
  const ExpenseParticipant(this.uid, this.name, this.share);

  factory ExpenseParticipant.fromMap(Map<String, dynamic> m) =>
      ExpenseParticipant(m['uid'] as String, m['name'] as String? ?? '', (m['share'] as num).toDouble());

  Map<String, dynamic> toMap() => {'uid': uid, 'name': name, 'share': share};
}

class ExpenseDoc {
  final String id;
  final String? groupId;
  final String groupName;
  final String description;
  final String category;
  final double amount;
  final String splitType;
  final List<ExpensePayer> payers;
  final List<ExpenseParticipant> participants;
  final List<String> memberIds;
  final String createdBy;
  final DateTime createdAt;
  final bool deleted;

  const ExpenseDoc({
    required this.id,
    required this.groupId,
    required this.groupName,
    required this.description,
    required this.category,
    required this.amount,
    required this.splitType,
    required this.payers,
    required this.participants,
    required this.memberIds,
    required this.createdBy,
    required this.createdAt,
    required this.deleted,
  });

  double shareOf(String uid) => participants.where((p) => p.uid == uid).fold(0, (a, p) => a + p.share);
  double paidBy(String uid) => payers.where((p) => p.uid == uid).fold(0, (a, p) => a + p.amount);

  factory ExpenseDoc.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return ExpenseDoc(
      id: doc.id,
      groupId: d['groupId'] as String?,
      groupName: d['groupName'] as String? ?? 'Friends',
      description: d['description'] as String? ?? '',
      category: d['category'] as String? ?? 'Other',
      amount: (d['amount'] as num).toDouble(),
      splitType: d['splitType'] as String? ?? 'equal',
      payers: ((d['payers'] as List?) ?? const []).map((e) => ExpensePayer.fromMap((e as Map).cast<String, dynamic>())).toList(),
      participants:
          ((d['participants'] as List?) ?? const []).map((e) => ExpenseParticipant.fromMap((e as Map).cast<String, dynamic>())).toList(),
      memberIds: (d['memberIds'] as List?)?.cast<String>() ?? const [],
      createdBy: d['createdBy'] as String? ?? '',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      deleted: d['deleted'] as bool? ?? false,
    );
  }
}

class SettlementDoc {
  final String id;
  final String? groupId;
  final String fromUid;
  final String fromName;
  final String toUid;
  final String toName;
  final double amount;
  final DateTime createdAt;

  const SettlementDoc({
    required this.id,
    required this.groupId,
    required this.fromUid,
    required this.fromName,
    required this.toUid,
    required this.toName,
    required this.amount,
    required this.createdAt,
  });

  factory SettlementDoc.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return SettlementDoc(
      id: doc.id,
      groupId: d['groupId'] as String?,
      fromUid: d['fromUid'] as String,
      fromName: d['fromName'] as String? ?? '',
      toUid: d['toUid'] as String,
      toName: d['toName'] as String? ?? '',
      amount: (d['amount'] as num).toDouble(),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class NotificationDoc {
  final String id;
  final String title;
  final String body;
  final String type;
  final bool read;
  final DateTime createdAt;
  /// uid of the user who triggered this notification (e.g. the friend-request sender).
  final String? actorUid;
  /// For friend_request notifications: the friendships doc id to accept/decline.
  final String? requestId;
  /// For friend_request notifications: actor's display name.
  final String? actorName;
  /// For friend_request notifications: actor's email.
  final String? actorEmail;

  const NotificationDoc({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.read,
    required this.createdAt,
    this.actorUid,
    this.requestId,
    this.actorName,
    this.actorEmail,
  });

  factory NotificationDoc.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return NotificationDoc(
      id: doc.id,
      title: d['title'] as String? ?? '',
      body: d['body'] as String? ?? '',
      type: d['type'] as String? ?? 'expense',
      read: d['read'] as bool? ?? false,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      actorUid: d['actorUid'] as String?,
      requestId: d['requestId'] as String?,
      actorName: d['actorName'] as String?,
      actorEmail: d['actorEmail'] as String?,
    );
  }
}

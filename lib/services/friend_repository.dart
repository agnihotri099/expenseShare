import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/firestore_models.dart';
import 'identifier_functions_client.dart';
import 'notification_repository.dart';

/// A user returned by [FriendRepository.searchUsers].
class UserSearchResult {
  final String uid;
  final String displayName;
  final String? username;
  final String? photoUrl;
  const UserSearchResult({required this.uid, required this.displayName, this.username, this.photoUrl});

  factory UserSearchResult.fromMap(Map<String, dynamic> m) => UserSearchResult(
        uid: m['uid'] as String,
        displayName: (m['displayName'] as String?) ?? '',
        username: m['username'] as String?,
        photoUrl: m['photoUrl'] as String?,
      );
}

/// A presentable search failure.
class UserSearchException implements Exception {
  final String message;
  const UserSearchException(this.message);
  @override
  String toString() => message;
}

/// Reads and writes friendships / friend-requests for the signed-in user.
///
/// Firestore shape
/// ───────────────
/// friendships/{id}
///   ownerUid    – the user who initiated the action
///   friendUid   – the other user (null while pending / not yet registered)
///   friendName  – display name of the other user
///   friendEmail – normalised email
///   status      – 'requested' | 'active' | 'pending'
///   memberUids  – uids that can read this doc via security rules
///   createdAt
///
/// A friend-request creates ONE doc owned by the sender (status='requested').
/// When the recipient accepts, a SECOND doc is written owned by the recipient
/// (status='active') and the sender's doc is also flipped to 'active'.
/// The `memberUids` field on the sender's doc includes both uids from the
/// moment the request is sent, so the recipient can see it in a query.
class FriendRepository {
  FriendRepository({FirebaseFirestore? firestore, IdentifierFunctionsClient? functions, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _functionsOverride = functions,
        _authOverride = auth,
        _notifications = NotificationRepository(firestore: firestore);
  final FirebaseFirestore _db;
  final NotificationRepository _notifications;
  final IdentifierFunctionsClient? _functionsOverride;
  final FirebaseAuth? _authOverride;
  IdentifierFunctionsClient? _functionsInstance;
  IdentifierFunctionsClient get _functions =>
      _functionsOverride ?? (_functionsInstance ??= IdentifierFunctionsClient());
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('friendships');

  /// Stable ID shared by both directions of a pair, so concurrent or repeated
  /// sends cannot create multiple request documents.
  static String requestDocumentId(String firstUid, String secondUid) {
    final pair = [firstUid, secondUid]..sort();
    return 'request_${pair[0].length}_${pair[0]}_${pair[1]}';
  }

  // ── Streams ────────────────────────────────────────────────────────────────

  /// All friendship docs where this user appears (active + pending + requested).
  Stream<List<FriendshipDoc>> watchFriends(String uid) {
    return _col
        .where('memberUids', arrayContains: uid)
        .snapshots()
        .map((s) => s.docs.map(FriendshipDoc.fromDoc).toList());
  }

  /// Friend-request docs sent TO [uid] that are still in 'requested' status.
  Stream<List<FriendshipDoc>> watchIncomingRequests(String uid) {
    return _col
        .where('friendUid', isEqualTo: uid)
        .where('status', isEqualTo: 'requested')
        .snapshots()
        .map((s) => s.docs.map(FriendshipDoc.fromDoc).toList());
  }

  // ── Lookups ────────────────────────────────────────────────────────────────

  /// Finds registered users by username (prefix), email or verified mobile
  /// number. Matching runs server-side so phone lookups use Firebase Auth's
  /// verified numbers and never expose private identifier mappings.
  Future<List<UserSearchResult>> searchUsers(String query) async {
    final user = _auth.currentUser;
    if (user == null) throw const UserSearchException('Please sign in again.');
    try {
      final result = await _functions.call('searchUsers', {'query': query.trim()}, idToken: await user.getIdToken());
      final list = (result['results'] as List?) ?? const [];
      return list
          .whereType<Map>()
          .map((m) => UserSearchResult.fromMap(Map<String, dynamic>.from(m)))
          .where((r) => r.uid != user.uid)
          .toList();
    } on IdentifierFunctionException catch (e) {
      if (e.code == 'functions-not-deployed') {
        // /users cannot be listed from the client (no bulk enumeration), so search needs the callable.
        throw const UserSearchException('Search is temporarily unavailable. Please try again later.');
      }
      throw UserSearchException(e.message);
    } on SocketException {
      throw const UserSearchException('No internet connection. Check your network and retry.');
    }
  }

  // ── Mutations ──────────────────────────────────────────────────────────────

  /// Sends a friend request from [senderUid].
  ///
  /// Pass [recipientUid] for a user found via [searchUsers]. Pass only [recipientEmail] to add someone by e-mail:
  /// the e-mail is resolved through the rate-limited search callable (profiles cannot be listed from the client);
  /// when no account matches, an invite-only pending doc is stored instead.
  ///
  /// A request is ONE document with a deterministic id, written in a transaction together with the recipient's
  /// notification, so concurrent or repeated sends (from either side) cannot create duplicates.
  Future<FriendRequestResult> sendFriendRequest({
    required String senderUid,
    required String senderName,
    String? senderEmail,
    String? recipientEmail,
    String? recipientUid,
  }) async {
    assert(recipientEmail != null || recipientUid != null);
    if (recipientUid == senderUid) return FriendRequestResult.self;

    var targetUid = recipientUid;
    var norm = (recipientEmail ?? '').trim().toLowerCase();
    if (targetUid == null) {
      if (norm.isEmpty) return FriendRequestResult.notFound;
      if (senderEmail != null && senderEmail.trim().toLowerCase() == norm) return FriendRequestResult.self;
      try {
        targetUid = (await searchUsers(norm)).firstOrNull?.uid;
      } catch (_) {
        targetUid = null; // callable unreachable: fall back to an invite
      }
    }

    if (targetUid == null) {
      // Not registered (as far as we can tell): invite-only doc, visible to the sender only.
      final existing = await _col
          .where('memberUids', arrayContains: senderUid)
          .where('friendEmail', isEqualTo: norm)
          .limit(1)
          .get();
      if (existing.docs.isNotEmpty) return FriendRequestResult.alreadyExists;
      await _col.add({
        'ownerUid': senderUid,
        'friendUid': null,
        'friendName': norm, // just the email until they sign up
        'friendEmail': norm,
        'status': 'pending',
        'memberUids': [senderUid],
        'createdAt': FieldValue.serverTimestamp(),
      });
      return FriendRequestResult.invited;
    }

    final recipientDoc = await _db.collection('users').doc(targetUid).get();
    if (!recipientDoc.exists) return FriendRequestResult.notFound;
    norm = ((recipientDoc.data()?['email'] as String?) ?? norm).trim().toLowerCase();
    if (norm.isEmpty) return FriendRequestResult.notFound;
    final recipientName = (recipientDoc.data()?['displayName'] as String?) ?? norm;

    final resolvedUid = targetUid;
    final requestRef = _col.doc(requestDocumentId(senderUid, resolvedUid));
    final created = await _db.runTransaction<bool>((transaction) async {
      final existing = await transaction.get(requestRef);
      if (existing.exists) return false;
      transaction.set(requestRef, {
        'ownerUid': senderUid,
        'friendUid': resolvedUid,
        'friendName': recipientName,
        'friendEmail': norm,
        'status': 'requested',
        'memberUids': [senderUid, resolvedUid],
        'createdAt': FieldValue.serverTimestamp(),
      });
      final note = NotificationInput(
        toUid: resolvedUid,
        actorUid: senderUid,
        actorName: senderName,
        actorEmail: senderEmail,
        type: 'friend_request',
        entityId: requestRef.id,
        title: 'Friend request',
        body: '$senderName wants to add you as a friend.',
      );
      transaction.set(_notifications.ref(note), note.toMap());
      return true;
    });

    return created ? FriendRequestResult.sent : FriendRequestResult.alreadyExists;
  }

  /// Accepts a friend request identified by [requestDocId], in ONE atomic batch:
  /// - flips the sender's request doc to `active`;
  /// - creates the acceptor's mirror doc under a deterministic id (a double-tap cannot create a second one);
  /// - notifies the sender.
  Future<void> acceptFriendRequest({
    required String requestDocId,
    required String acceptorUid,
    required String acceptorName,
    required String acceptorEmail,
    required String senderUid,
    required String senderName,
    required String senderEmail,
  }) async {
    // The request doc is owned by the sender, so its friendName/friendEmail
    // describe the ACCEPTOR. Read the sender's real profile instead.
    var resolvedName = senderName;
    var resolvedEmail = senderEmail;
    try {
      final profile = (await _db.collection('users').doc(senderUid).get()).data();
      final name = (profile?['displayName'] as String?)?.trim();
      final email = (profile?['email'] as String?)?.trim();
      if (name != null && name.isNotEmpty) resolvedName = name;
      if (email != null && email.isNotEmpty) resolvedEmail = email;
    } catch (_) {
      // Fall back to the values passed in.
    }
    if (resolvedEmail.trim().toLowerCase() == acceptorEmail.trim().toLowerCase()) {
      resolvedName = resolvedName == acceptorName ? 'Friend' : resolvedName;
    }

    final batch = _db.batch();
    batch.update(_col.doc(requestDocId), {'status': 'active'});
    batch.set(_col.doc('mirror_$requestDocId'), {
      'ownerUid': acceptorUid,
      'friendUid': senderUid,
      'friendName': resolvedName,
      'friendEmail': resolvedEmail.trim().toLowerCase(),
      'status': 'active',
      'memberUids': [acceptorUid, senderUid],
      'requestId': requestDocId,
      'createdAt': FieldValue.serverTimestamp(),
    });
    _notifications.stage(
        batch,
        NotificationInput(
          toUid: senderUid,
          actorUid: acceptorUid,
          actorName: acceptorName,
          type: 'friend',
          entityId: requestDocId,
          title: 'Friend request accepted',
          body: '$acceptorName accepted your friend request.',
        ));
    await batch.commit();
  }

  /// Repairs friendships saved by the old accept flow, which stored the
  /// accepter's own name/email as their friend. Returns how many were fixed.
  Future<int> repairSelfNamedFriendships({required String myUid, required String myEmail, required String myName}) async {
    final snap = await _col.where('ownerUid', isEqualTo: myUid).where('status', isEqualTo: 'active').get();
    var fixed = 0;
    for (final doc in snap.docs) {
      final d = doc.data();
      final friendUid = d['friendUid'] as String?;
      if (friendUid == null || friendUid == myUid) continue;
      final selfNamed = (d['friendEmail'] as String?)?.toLowerCase() == myEmail.toLowerCase() ||
          (d['friendName'] as String?) == myName;
      if (!selfNamed) continue;
      final profile = (await _db.collection('users').doc(friendUid).get()).data();
      final name = (profile?['displayName'] as String?)?.trim();
      final email = (profile?['email'] as String?)?.trim().toLowerCase();
      if (name == null || name.isEmpty || email == null || email.isEmpty) continue;
      await doc.reference.update({'friendName': name, 'friendEmail': email});
      fixed++;
    }
    return fixed;
  }

  /// Declines (deletes) a friend request. No notification sent to the sender
  /// per PRD FRIEND-003.
  Future<void> declineFriendRequest(String requestDocId) async {
    await _col.doc(requestDocId).delete();
  }
}

// ── Result enum ─────────────────────────────────────────────────────────────

enum FriendRequestResult {
  /// Request sent successfully to a registered user.
  sent,

  /// Email belongs to an unregistered user — invite email queued.
  invited,

  /// A friendship or pending request already exists.
  alreadyExists,

  /// User tried to add themselves.
  self,

  /// The selected user no longer exists.
  notFound,
}

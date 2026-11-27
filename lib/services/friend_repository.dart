import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/firestore_models.dart';
import 'identifier_functions_client.dart';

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
        _authOverride = auth;
  final FirebaseFirestore _db;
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

  /// Looks up a registered user by email. Returns their uid + displayName, or
  /// null if no account is found.
  Future<({String uid, String name})?> findUserByEmail(String email) async {
    final norm = email.trim().toLowerCase();
    final snap = await _db
        .collection('users')
        .where('email', isEqualTo: norm)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    final doc = snap.docs.first;
    return (
      uid: doc.id,
      name: (doc.data()['displayName'] as String?) ?? '',
    );
  }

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
        // Until searchUsers is deployed, email search still works directly.
        final email = query.trim().toLowerCase();
        if (RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
          final match = await findUserByEmail(email);
          return [
            if (match != null && match.uid != user.uid) UserSearchResult(uid: match.uid, displayName: match.name),
          ];
        }
        throw const UserSearchException('Username and mobile search require the latest Firebase Functions deployment.');
      }
      throw UserSearchException(e.message);
    } on SocketException {
      throw const UserSearchException('No internet connection. Check your network and retry.');
    }
  }

  // ── Mutations ──────────────────────────────────────────────────────────────

  /// Sends a friend request from [senderUid] to the user with [recipientEmail].
  ///
  /// Returns a [FriendRequestResult] describing what happened so the UI can
  /// show the right message.
  ///
  /// Pass [recipientUid] for a user found via [searchUsers]; their email and
  /// name are read from their profile. Pass only [recipientEmail] to invite
  /// someone who is not registered yet.
  Future<FriendRequestResult> sendFriendRequest({
    required String senderUid,
    required String senderName,
    String? recipientEmail,
    String? recipientUid,
  }) async {
    assert(recipientEmail != null || recipientUid != null);
    if (recipientUid == senderUid) return FriendRequestResult.self;

    DocumentSnapshot<Map<String, dynamic>>? recipientDoc;
    if (recipientUid != null) {
      recipientDoc = await _db.collection('users').doc(recipientUid).get();
      if (!recipientDoc.exists) return FriendRequestResult.notFound;
    }
    final norm = ((recipientDoc?.data()?['email'] as String?) ?? recipientEmail ?? '').trim().toLowerCase();
    if (norm.isEmpty) return FriendRequestResult.notFound;

    // Guard: can't add yourself.
    final me = await _db.collection('users').doc(senderUid).get();
    final myEmail = (me.data()?['email'] as String?)?.toLowerCase() ?? '';
    if (myEmail == norm) {
      return FriendRequestResult.self;
    }

    // Guard: request / friendship already exists (either direction).
    final existing = await _col
        .where('memberUids', arrayContains: senderUid)
        .where('friendEmail', isEqualTo: norm)
        .limit(1)
        .get();
    if (existing.docs.isNotEmpty) {
      return FriendRequestResult.alreadyExists;
    }

    // Look up whether recipient is a registered user.
    final DocumentSnapshot<Map<String, dynamic>>? match = recipientDoc ??
        (await _db.collection('users').where('email', isEqualTo: norm).limit(1).get()).docs.firstOrNull;

    if (match == null) {
      // Recipient not registered — create an invite-only pending doc.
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

    final resolvedUid = match.id;
    final recipientName = (match.data()?['displayName'] as String?) ?? norm;

    // Guard: check the reverse direction too (they already sent us a request).
    final reverse = await _col
        .where('ownerUid', isEqualTo: resolvedUid)
        .where('friendUid', isEqualTo: senderUid)
        .limit(1)
        .get();
    if (reverse.docs.isNotEmpty) {
      return FriendRequestResult.alreadyExists;
    }

    // A deterministic ID plus transaction makes the request idempotent even
    // when both clients submit at nearly the same time.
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
      return true;
    });

    if (!created) return FriendRequestResult.alreadyExists;

    return FriendRequestResult.sent;
  }

  /// Accepts a friend request identified by [requestDocId].
  ///
  /// - Flips the sender's doc to `status: 'active'`.
  /// - Creates a mirrored doc owned by the acceptor.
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

    // Flip the original request to active.
    batch.update(_col.doc(requestDocId), {'status': 'active'});

    // Create the mirror doc for the acceptor.
    final mirrorRef = _col.doc();
    batch.set(mirrorRef, {
      'ownerUid': acceptorUid,
      'friendUid': senderUid,
      'friendName': resolvedName,
      'friendEmail': resolvedEmail.trim().toLowerCase(),
      'status': 'active',
      'memberUids': [acceptorUid, senderUid],
      'createdAt': FieldValue.serverTimestamp(),
    });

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

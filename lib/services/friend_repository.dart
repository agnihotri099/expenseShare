import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/firestore_models.dart';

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
  FriendRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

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

  // ── Mutations ──────────────────────────────────────────────────────────────

  /// Sends a friend request from [senderUid] to the user with [recipientEmail].
  ///
  /// Returns a [FriendRequestResult] describing what happened so the UI can
  /// show the right message.
  Future<FriendRequestResult> sendFriendRequest({
    required String senderUid,
    required String senderName,
    required String recipientEmail,
  }) async {
    final norm = recipientEmail.trim().toLowerCase();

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
    final match = await _db
        .collection('users')
        .where('email', isEqualTo: norm)
        .limit(1)
        .get();

    if (match.docs.isEmpty) {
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

    final recipientUid = match.docs.first.id;
    final recipientData = match.docs.first.data();
    final recipientName =
        (recipientData['displayName'] as String?) ?? norm;

    // Guard: check the reverse direction too (they already sent us a request).
    final reverse = await _col
        .where('ownerUid', isEqualTo: recipientUid)
        .where('friendUid', isEqualTo: senderUid)
        .limit(1)
        .get();
    if (reverse.docs.isNotEmpty) {
      return FriendRequestResult.alreadyExists;
    }

    // A deterministic ID plus transaction makes the request idempotent even
    // when both clients submit at nearly the same time.
    final requestRef = _col.doc(requestDocumentId(senderUid, recipientUid));
    final created = await _db.runTransaction<bool>((transaction) async {
      final existing = await transaction.get(requestRef);
      if (existing.exists) return false;
      transaction.set(requestRef, {
        'ownerUid': senderUid,
        'friendUid': recipientUid,
        'friendName': recipientName,
        'friendEmail': norm,
        'status': 'requested',
        'memberUids': [senderUid, recipientUid],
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
    final batch = _db.batch();

    // Flip the original request to active.
    batch.update(_col.doc(requestDocId), {'status': 'active'});

    // Create the mirror doc for the acceptor.
    final mirrorRef = _col.doc();
    batch.set(mirrorRef, {
      'ownerUid': acceptorUid,
      'friendUid': senderUid,
      'friendName': senderName,
      'friendEmail': senderEmail.trim().toLowerCase(),
      'status': 'active',
      'memberUids': [acceptorUid, senderUid],
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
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
}

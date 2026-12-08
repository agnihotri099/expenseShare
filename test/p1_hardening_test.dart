// Unit tests for the pre-launch hardening changes (client side). Security RULES are verified separately against the
// real Firestore emulator by e2e/load/edge.mjs; fake_cloud_firestore here has no rules engine.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/models/firestore_models.dart';
import 'package:hello_world/services/expense_repository.dart';
import 'package:hello_world/services/friend_repository.dart';
import 'package:hello_world/services/group_repository.dart';
import 'package:hello_world/services/notification_repository.dart';
import 'package:hello_world/services/settlement_repository.dart';
import 'package:hello_world/widgets/app_widgets.dart';

void main() {
  // fake_cloud_firestore installs its FieldValue factory when constructed; make sure that happens before any
  // FieldValue.serverTimestamp() is evaluated (NotificationInput.toMap does so).
  setUp(() => FakeFirebaseFirestore());

  group('Validators.amount', () {
    test('accepts ordinary amounts', () {
      for (final ok in ['0.01', '1', '60', '12.34', '9999999.99', '10000000', ' 45 ']) {
        expect(Validators.amount(ok), isNull, reason: ok);
      }
    });
    test('rejects zero, negative, non-numeric, non-finite, huge and sub-cent amounts', () {
      for (final bad in ['', 'abc', '0', '-5', '0.001', '12.345', '99999999999999', '10000000.01', 'Infinity', '-Infinity', 'NaN', '1e999']) {
        expect(Validators.amount(bad), isNotNull, reason: '"$bad" must be rejected');
      }
    });
  });

  group('NotificationInput', () {
    test('document id is deterministic per event: <type>_<entityId>', () {
      const n = NotificationInput(toUid: 'u', actorUid: 'a', type: 'expense', entityId: 'e1', title: 't', body: 'b');
      expect(n.docId, 'expense_e1');
      expect(n.toMap()['entityId'], 'e1');
      expect(n.toMap()['read'], false);
      expect(n.toMap().containsKey('requestId'), isFalse);
    });
    test('friend-request notifications keep requestId for the existing UI', () {
      const n = NotificationInput(toUid: 'u', actorUid: 'a', type: 'friend_request', entityId: 'request_1_a_b', title: 't', body: 'b');
      expect(n.toMap()['requestId'], 'request_1_a_b');
    });
  });

  group('ExpenseRepository.createExpense fan-out', () {
    test('one expense + one notification per OTHER participant, in a handful of batches (100 people)', () async {
      final fs = FakeFirebaseFirestore();
      final repo = ExpenseRepository(firestore: fs, notifications: NotificationRepository(firestore: fs));
      final people = [for (var i = 0; i < 100; i++) 'u$i'];
      final id = await repo.createExpense(
        groupId: null,
        groupName: 'Friends',
        description: 'Mega party',
        category: 'Food',
        amount: 1000,
        splitType: 'equal',
        payers: [const ExpensePayer('u0', 'U0', 1000)],
        participants: [for (final p in people) ExpenseParticipant(p, p, 10)],
        createdBy: 'u0',
      );
      expect((await fs.collection('expenses').get()).size, 1);
      var total = 0;
      for (final p in people.skip(1)) {
        final items = await fs.collection('notifications').doc(p).collection('items').get();
        expect(items.docs.single.id, 'expense_$id', reason: 'deterministic id per event');
        total++;
      }
      expect(total, 99);
      expect((await fs.collection('notifications').doc('u0').collection('items').get()).size, 0, reason: 'creator is not notified');
    });
  });

  group('SettlementRepository.recordSettlement', () {
    test('writes the payment and its notification together, from the payer', () async {
      final fs = FakeFirebaseFirestore();
      final repo = SettlementRepository(firestore: fs, notifications: NotificationRepository(firestore: fs));
      await repo.recordSettlement(fromUid: 'carol', fromName: 'Carol', toUid: 'alice', toName: 'Alice', amount: 10);
      final s = (await fs.collection('settlements').get()).docs.single;
      expect(s['fromUid'], 'carol');
      expect(s['toUid'], 'alice');
      expect(s['memberIds'], ['carol', 'alice']);
      final n = (await fs.collection('notifications').doc('alice').collection('items').get()).docs.single;
      expect(n.id, 'settle_${s.id}');
      expect(n['actorUid'], 'carol');
    });
  });

  group('FriendRepository', () {
    Future<FakeFirebaseFirestore> seeded() async {
      final fs = FakeFirebaseFirestore();
      await fs.collection('users').doc('alice').set({'displayName': 'Alice', 'email': 'alice@x.com'});
      await fs.collection('users').doc('bob').set({'displayName': 'Bob', 'email': 'bob@x.com'});
      return fs;
    }

    test('a request is one deterministic doc and writes the recipient notification with it; resending is a no-op', () async {
      final fs = await seeded();
      final repo = FriendRepository(firestore: fs);
      final first = await repo.sendFriendRequest(senderUid: 'alice', senderName: 'Alice', senderEmail: 'alice@x.com', recipientUid: 'bob');
      final again = await repo.sendFriendRequest(senderUid: 'alice', senderName: 'Alice', senderEmail: 'alice@x.com', recipientUid: 'bob');
      final reverse = await repo.sendFriendRequest(senderUid: 'bob', senderName: 'Bob', recipientUid: 'alice');
      expect(first, FriendRequestResult.sent);
      expect(again, FriendRequestResult.alreadyExists);
      expect(reverse, FriendRequestResult.alreadyExists, reason: 'B→A after A→B must not create a second request');
      final id = FriendRepository.requestDocumentId('alice', 'bob');
      expect((await fs.collection('friendships').get()).docs.map((d) => d.id), [id]);
      final n = (await fs.collection('notifications').doc('bob').collection('items').get()).docs.single;
      expect(n.id, 'friend_request_$id');
      expect(n['requestId'], id);
    });

    test('accepting writes ONE deterministic mirror even when tapped repeatedly, and notifies the sender', () async {
      final fs = await seeded();
      final repo = FriendRepository(firestore: fs);
      await repo.sendFriendRequest(senderUid: 'alice', senderName: 'Alice', recipientUid: 'bob');
      final id = FriendRepository.requestDocumentId('alice', 'bob');
      for (var i = 0; i < 3; i++) {
        await repo.acceptFriendRequest(
            requestDocId: id, acceptorUid: 'bob', acceptorName: 'Bob', acceptorEmail: 'bob@x.com',
            senderUid: 'alice', senderName: 'x', senderEmail: 'alice@x.com');
      }
      final mine = await fs.collection('friendships').where('ownerUid', isEqualTo: 'bob').get();
      expect(mine.docs.single.id, 'mirror_$id');
      expect(mine.docs.single['requestId'], id);
      expect((await fs.collection('friendships').doc(id).get())['status'], 'active');
      expect((await fs.collection('notifications').doc('alice').collection('items').get()).docs.single.id, 'friend_$id');
    });

    test('an unregistered e-mail becomes an invite when the lookup callable is unreachable', () async {
      final fs = await seeded();
      // No FirebaseAuth instance in unit tests → searchUsers throws → treated as unreachable → invite path.
      final r = await FriendRepository(firestore: fs)
          .sendFriendRequest(senderUid: 'alice', senderName: 'Alice', recipientEmail: ' New@X.com ');
      expect(r, FriendRequestResult.invited);
      final d = (await fs.collection('friendships').get()).docs.single;
      expect(d['status'], 'pending');
      expect(d['friendEmail'], 'new@x.com');
      expect(d['memberUids'], ['alice']);
    });
  });

  group('GroupRepository', () {
    test('createGroup puts the creator first (rules verify the other members are the creator\'s friends)', () async {
      final fs = FakeFirebaseFirestore();
      await GroupRepository(firestore: fs).createGroup(
        name: ' Trip ',
        type: 'Trip',
        createdBy: 'me',
        memberInfo: {'b': const GroupMemberInfo('B', 'b@x.com'), 'me': const GroupMemberInfo('Me', 'm@x.com')},
      );
      final g = (await fs.collection('groups').get()).docs.single;
      expect(g['memberIds'], ['me', 'b']);
      expect(g['name'], 'Trip');
    });
    test('removeMember removes the uid and its member info', () async {
      final fs = FakeFirebaseFirestore();
      final repo = GroupRepository(firestore: fs);
      final id = await repo.createGroup(
        name: 'Trip', type: 'Trip', createdBy: 'me',
        memberInfo: {'me': const GroupMemberInfo('Me', 'm@x.com'), 'b': const GroupMemberInfo('B', 'b@x.com')});
      await repo.removeMember(groupId: id, uid: 'b');
      final g = await fs.collection('groups').doc(id).get();
      expect(g['memberIds'], ['me']);
      expect((g['memberInfo'] as Map).keys, ['me']);
    });
  });
}

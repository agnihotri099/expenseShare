import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/core/routes.dart';
import 'package:hello_world/models/firestore_models.dart';
import 'package:hello_world/providers/auth_providers.dart';
import 'package:hello_world/providers/currency_provider.dart';
import 'package:hello_world/providers/data_providers.dart';
import 'package:hello_world/screens/groups_screens.dart';
import 'package:hello_world/services/expense_repository.dart';
import 'package:hello_world/widgets/app_widgets.dart' show PrimaryButton;
import 'package:hello_world/services/friend_repository.dart';
import 'package:hello_world/services/group_repository.dart';
import 'package:hello_world/services/notification_repository.dart';
import 'package:hello_world/services/settlement_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'widget_test.dart' show FakeAuthRepository;

List<Override> _overrides(FakeFirebaseFirestore fs) => [
      authRepositoryProvider.overrideWithValue(FakeAuthRepository(FakeAuthRepository.verified)),
      currencyRepositoryProvider.overrideWithValue(CurrencyRepository(firestore: fs)),
      friendRepositoryProvider.overrideWithValue(FriendRepository(firestore: fs)),
      groupRepositoryProvider.overrideWithValue(GroupRepository(firestore: fs)),
      expenseRepositoryProvider.overrideWithValue(ExpenseRepository(firestore: fs, notifications: NotificationRepository(firestore: fs))),
      settlementRepositoryProvider.overrideWithValue(SettlementRepository(firestore: fs, notifications: NotificationRepository(firestore: fs))),
    ];

Future<void> _until(bool Function() ok, [String what = 'data']) async {
  for (var i = 0; i < 200 && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(ok(), isTrue, reason: 'timed out waiting for $what');
}

Future<void> _seedExpense(FakeFirebaseFirestore fs, {String? groupId, required double amount}) =>
    fs.collection('expenses').add({
      'groupId': groupId,
      'groupName': groupId ?? 'Friends',
      'description': 'Dinner',
      'category': 'Food',
      'amount': amount,
      'splitType': 'equal',
      'payers': [
        {'uid': 'u1', 'name': 'Me', 'amount': amount}
      ],
      'participants': [
        {'uid': 'u1', 'name': 'Me', 'share': amount / 2},
        {'uid': 'u2', 'name': 'Friend', 'share': amount / 2},
      ],
      'memberIds': ['u1', 'u2'],
      'createdBy': 'u1',
      'createdAt': Timestamp.now(),
      'deleted': false,
    });

void main() {
  test('createGroup stores the chosen currency; old groups have none', () async {
    final fs = FakeFirebaseFirestore();
    final repo = GroupRepository(firestore: fs);
    final id = await repo.createGroup(
      name: 'Paris',
      type: 'Trip',
      createdBy: 'u1',
      memberInfo: {'u1': const GroupMemberInfo('Me', 'a@b.com')},
      currency: 'EUR',
    );
    final legacy = await repo.createGroup(
      name: 'Legacy',
      type: 'Other',
      createdBy: 'u1',
      memberInfo: {'u1': const GroupMemberInfo('Me', 'a@b.com')},
    );
    expect(GroupDoc.fromDoc(await fs.collection('groups').doc(id).get()).currency, 'EUR');
    expect(GroupDoc.fromDoc(await fs.collection('groups').doc(legacy).get()).currency, isNull);
  });

  test('group amounts use the group currency; global totals only count the primary currency', () async {
    final fs = FakeFirebaseFirestore();
    await fs.collection('users').doc('u1').set({'displayName': 'Test', 'defaultCurrency': 'USD'});
    await fs.collection('groups').doc('g_eur').set({
      'name': 'Paris', 'type': 'Trip', 'memberIds': ['u1', 'u2'], 'createdBy': 'u1', 'currency': 'EUR',
      'memberInfo': {'u1': {'name': 'Me', 'email': ''}, 'u2': {'name': 'Friend', 'email': ''}},
      'createdAt': Timestamp.now(),
    });
    await fs.collection('groups').doc('g_old').set({
      'name': 'Flat', 'type': 'Home', 'memberIds': ['u1', 'u2'], 'createdBy': 'u1', // no currency: legacy
      'memberInfo': {'u1': {'name': 'Me', 'email': ''}, 'u2': {'name': 'Friend', 'email': ''}},
      'createdAt': Timestamp.now(),
    });
    await fs.collection('friendships').doc('f1').set({
      'ownerUid': 'u1', 'friendUid': 'u2', 'friendName': 'Friend', 'friendEmail': 'f@x.com',
      'status': 'active', 'memberUids': ['u1', 'u2'], 'createdAt': Timestamp.now(),
    });
    await _seedExpense(fs, groupId: 'g_eur', amount: 100); // EUR: I'm owed 50 EUR
    await _seedExpense(fs, groupId: 'g_old', amount: 40); // primary: I'm owed 20 USD
    await _seedExpense(fs, groupId: null, amount: 10); // friends: I'm owed 5 USD

    final container = ProviderContainer(overrides: _overrides(fs));
    addTearDown(container.dispose);
    container.listen(authStateProvider, (_, _) {});
    container.listen(currencyProvider, (_, _) {});
    // Keep the derived providers actively listened so their streams stay subscribed.
    for (final p in [friendsProvider, groupsProvider, myExpensesUiProvider, groupExpensesUiProvider('g_eur'), reportsProvider(ReportPeriod.thisMonth)]) {
      container.listen(p, (_, _) {});
    }
    await _until(() => container.read(currentUserProvider) != null, 'user');
    await _until(() => container.read(currencyProvider).code == 'USD');
    await _until(() => container.read(friendsProvider).hasValue, 'friends');
    await _until(() => container.read(groupsProvider).hasValue, 'groups');

    // Each group shows amounts in its own currency (legacy -> primary).
    expect(container.read(currencyForGroupProvider('g_eur')).code, 'EUR');
    expect(container.read(currencyForGroupProvider('g_eur')).format(50), '€50.00');
    expect(container.read(currencyForGroupProvider('g_old')).code, 'USD');
    expect(container.read(currencyForGroupProvider(null)).code, 'USD');
    final groups = {for (final g in container.read(groupsProvider).value!) g.id: g};
    expect(groups['g_eur']!.currency, 'EUR');
    expect(groups['g_eur']!.balance, 50);
    expect(groups['g_old']!.currency, isNull);

    // The friend balance must NOT add 50 EUR to the USD debts: 20 + 5 only.
    final friend = container.read(friendsProvider).value!.single;
    expect(friend.balance, 25);
    expect(dashboardTotals(container.read(friendsProvider).value!).owed, 25);

    // Reports likewise count primary-currency spending only (40 + 10).
    final report = container.read(reportsProvider(ReportPeriod.thisMonth)).value!;
    expect(report.totalSpent, 50);

    // The EUR expense is tagged for display in the group's currency.
    await _until(() => container.read(groupExpensesUiProvider('g_eur')).hasValue);
    expect(container.read(groupExpensesUiProvider('g_eur')).value!.single.currency, 'EUR');
  });

  testWidgets('Create group: currency defaults to primary and can be changed per group', (t) async {
    final fs = FakeFirebaseFirestore();
    await t.runAsync(() async {
      await fs.collection('users').doc('u1').set({'displayName': 'Test', 'defaultCurrency': 'INR'});
      await fs.collection('friendships').doc('f1').set({
        'ownerUid': 'u1', 'friendUid': 'u2', 'friendName': 'Friend', 'friendEmail': 'f@x.com',
        'status': 'active', 'memberUids': ['u1', 'u2'], 'createdAt': Timestamp.now(),
      });
    });

    Future<String?> createGroup({String? pickCurrency}) async {
      await t.pumpWidget(const SizedBox()); // fresh tree + fresh providers per run
      await t.pumpWidget(ProviderScope(
        overrides: _overrides(fs),
        child: MaterialApp(routes: Routes.table, home: const Scaffold(body: SizedBox())),
      ));
      // On top of a base route, like the real app, so the success pop has somewhere to go.
      Navigator.of(t.element(find.byType(Scaffold))).push(MaterialPageRoute<void>(builder: (_) => const CreateGroupScreen()));
      await t.pump(const Duration(milliseconds: 400));
      for (var i = 0; i < 20; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 50));
      }
      await t.enterText(find.byType(TextFormField).first, 'Trip ${pickCurrency ?? 'default'}');
      if (pickCurrency != null) {
        await t.tap(find.text('$pickCurrency · €'));
        await t.pump();
      }
      await t.tap(find.text('Friend'));
      await t.pump();
      final submit = find.widgetWithText(PrimaryButton, 'Create group');
      await t.ensureVisible(submit);
      await t.tap(submit);
      await t.pump();
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump(const Duration(seconds: 1));
      final snap = await t.runAsync(() => fs.collection('groups').where('name', isEqualTo: 'Trip ${pickCurrency ?? 'default'}').get());
      return snap!.docs.single.data()['currency'] as String?;
    }

    // Untouched picker -> primary currency (INR here).
    expect(await createGroup(), 'INR');
    // Explicit choice wins, independent of the primary currency.
    expect(await createGroup(pickCurrency: 'EUR'), 'EUR');
    // The primary currency itself is untouched.
    final user = await t.runAsync(() => fs.collection('users').doc('u1').get());
    expect(user!.data()!['defaultCurrency'], 'INR');
  });
}

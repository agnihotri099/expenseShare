import 'dart:async';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/core/routes.dart';
import 'package:hello_world/widgets/app_widgets.dart';
import 'package:hello_world/main.dart';
import 'package:hello_world/models/app_user.dart';
import 'package:hello_world/models/firestore_models.dart';
import 'package:hello_world/providers/auth_providers.dart';
import 'package:hello_world/providers/currency_provider.dart';
import 'package:hello_world/providers/data_providers.dart';
import 'package:hello_world/services/auth_repository.dart';
import 'package:hello_world/services/expense_repository.dart';
import 'package:hello_world/services/friend_repository.dart';
import 'package:hello_world/services/group_repository.dart';
import 'package:hello_world/services/notification_repository.dart';
import 'package:hello_world/services/settlement_repository.dart';
import 'package:hello_world/services/user_profile_repository.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository([AppUser? initial]) : _user = initial;

  AppUser? _user;
  final _controller = StreamController<AppUser?>.broadcast();
  int signInCalls = 0;
  Completer<void>? gate;
  String? failWith;

  static const verified = AppUser(
      uid: 'u1', email: 'a@b.com', displayName: 'Test User', emailVerified: true, usesPassword: true, username: 'test_user');
  static const noUsername = AppUser(
      uid: 'u1', email: 'a@b.com', displayName: 'Test User', emailVerified: true, usesPassword: true);
  static const googleOnly = AppUser(
      uid: 'u2', email: 'g@gmail.com', displayName: 'Google User', emailVerified: true, usesPassword: false,
      usesGoogle: true, username: 'g_user');
  static const unverified = AppUser(
      uid: 'u1', email: 'a@b.com', displayName: 'Test User', emailVerified: false, usesPassword: true);

  @override
  Stream<AppUser?> userChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  AppUser? get currentUser => _user;

  @override
  Future<AppUser> signIn({required String email, required String password}) async {
    signInCalls++;
    await gate?.future;
    if (failWith != null) throw AuthFailure(failWith!);
    _user = verified;
    _controller.add(_user);
    return verified;
  }

  @override
  Future<AppUser> signUp({required String name, required String email, required String password}) async {
    _user = unverified;
    _controller.add(_user);
    return unverified;
  }

  @override
  Future<AppUser?> signInWithGoogle() async => null;
  @override
  Future<void> sendPasswordReset(String email) async {}
  @override
  Future<void> sendEmailVerification() async {}
  @override
  Future<AppUser?> reloadUser() async => _user;
  @override
  Future<void> signOut() async {
    _user = null;
    _controller.add(null);
  }
}

class _ResetAuth extends FakeAuthRepository {
  final sent = <String>[];
  @override
  Future<void> sendPasswordReset(String email) async {
    if (email.endsWith('@gmail.com')) throw const AuthFailure(googleOnlyMessage, 'google-account');
    sent.add(email);
  }
}

class FakeProfileRepository implements UserProfileRepository {
  final synced = <String>[];
  @override
  Future<void> ensureProfile(AppUser user) async => synced.add(user.uid);
}

Widget app(FakeAuthRepository auth, [FakeProfileRepository? profile, FakeFirebaseFirestore? firestore]) {
  final fs = firestore ?? FakeFirebaseFirestore();
  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      userProfileRepositoryProvider.overrideWithValue(profile ?? FakeProfileRepository()),
      friendRepositoryProvider.overrideWithValue(FriendRepository(firestore: fs)),
      groupRepositoryProvider.overrideWithValue(GroupRepository(firestore: fs)),
      expenseRepositoryProvider.overrideWithValue(ExpenseRepository(firestore: fs, notifications: NotificationRepository(firestore: fs))),
      settlementRepositoryProvider.overrideWithValue(SettlementRepository(firestore: fs, notifications: NotificationRepository(firestore: fs))),
      notificationRepositoryProvider.overrideWithValue(NotificationRepository(firestore: fs)),
    ],
    child: const ExpenseShareApp(),
  );
}

void main() {
  testWidgets('signed-out launch goes splash -> onboarding', (tester) async {
    await tester.pumpWidget(app(FakeAuthRepository()));
    expect(find.text('ExpenseShare'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Split expenses easily'), findsOneWidget);
  });

  testWidgets('restored verified session skips login and opens home', (tester) async {
    await tester.pumpWidget(app(FakeAuthRepository(FakeAuthRepository.verified)));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Test'), findsOneWidget);
    expect(find.text('Total balance'), findsOneWidget);
  });

  testWidgets('verified session without a username must set one up first', (tester) async {
    await tester.pumpWidget(app(FakeAuthRepository(FakeAuthRepository.noUsername)));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Choose a username'), findsOneWidget);
    expect(find.text('Total balance'), findsNothing);
    // Continue without a username is rejected by validation.
    await tester.tap(find.widgetWithText(InkWell, 'Continue').first);
    await tester.pumpAndSettle();
    expect(find.text('Username is required'), findsOneWidget);
  });

  test('routing gate: login → verify email → username setup → home', () {
    expect(Routes.forUser(null), Routes.login);
    expect(Routes.forUser(FakeAuthRepository.unverified), Routes.verifyEmail);
    expect(Routes.forUser(FakeAuthRepository.noUsername), Routes.setupProfile);
    expect(Routes.forUser(FakeAuthRepository.verified), Routes.home);
    expect(Routes.forUser(FakeAuthRepository.googleOnly), Routes.home);
  });

  test('Google-only accounts are detected from providers', () {
    expect(FakeAuthRepository.googleOnly.isGoogleOnly, isTrue);
    expect(FakeAuthRepository.verified.isGoogleOnly, isFalse);
    // Password account that later linked Google keeps its password.
    const linked = AppUser(
        uid: 'u3', email: 'x@y.com', displayName: 'X', emailVerified: true, usesPassword: true, usesGoogle: true);
    expect(linked.isGoogleOnly, isFalse);
  });

  testWidgets('settings hides password change for Google-only accounts', (tester) async {
    Future<void> pumpSettings(AppUser user) async {
      final fs = FakeFirebaseFirestore();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository(user)),
          friendRepositoryProvider.overrideWithValue(FriendRepository(firestore: fs)),
        ],
        child: MaterialApp(home: Builder(builder: Routes.table[Routes.settings]!)),
      ));
      await tester.pumpAndSettle();
    }

    await pumpSettings(FakeAuthRepository.googleOnly);
    expect(find.text('Change password'), findsNothing);
    expect(find.text('Signed in with Google'), findsOneWidget);

    await pumpSettings(FakeAuthRepository.verified);
    expect(find.text('Change password'), findsOneWidget);
  });

  test('accepting a request stores the SENDER as the accepter\'s friend, not themselves', () async {
    final fs = FakeFirebaseFirestore();
    await fs.collection('users').doc('alice').set({'displayName': 'Alice', 'email': 'alice@x.com'});
    await fs.collection('users').doc('bob').set({'displayName': 'Bob', 'email': 'bob@x.com'});
    final repo = FriendRepository(firestore: fs);
    await repo.sendFriendRequest(senderUid: 'alice', senderName: 'Alice', recipientUid: 'bob');
    final req = (await fs.collection('friendships').get()).docs.single;
    // The request doc is owned by Alice but describes Bob (the recipient).
    expect(req['friendName'], 'Bob');
    await repo.acceptFriendRequest(
      requestDocId: req.id,
      acceptorUid: 'bob',
      acceptorName: 'Bob',
      acceptorEmail: 'bob@x.com',
      senderUid: 'alice',
      senderName: req['friendName'] as String, // what the UI passes (wrong value)
      senderEmail: req['friendEmail'] as String,
    );
    final mirror = (await fs.collection('friendships').where('ownerUid', isEqualTo: 'bob').get()).docs.single;
    expect(mirror['friendUid'], 'alice');
    expect(mirror['friendName'], 'Alice');
    expect(mirror['friendEmail'], 'alice@x.com');
  });

  test('repair fixes friendships that were saved with the user\'s own name', () async {
    final fs = FakeFirebaseFirestore();
    await fs.collection('users').doc('alice').set({'displayName': 'Alice', 'email': 'alice@x.com'});
    await fs.collection('friendships').doc('m').set({
      'ownerUid': 'bob', 'friendUid': 'alice', 'friendName': 'Bob', 'friendEmail': 'bob@x.com',
      'status': 'active', 'memberUids': ['bob', 'alice'],
    });
    final fixed = await FriendRepository(firestore: fs)
        .repairSelfNamedFriendships(myUid: 'bob', myEmail: 'bob@x.com', myName: 'Bob');
    expect(fixed, 1);
    expect((await fs.collection('friendships').doc('m').get())['friendName'], 'Alice');
  });

  testWidgets('changing currency updates amounts app-wide and is saved to the profile', (tester) async {
    final fs = FakeFirebaseFirestore();
    ProviderContainer newSession() => ProviderContainer(overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository(FakeAuthRepository.verified)),
          currencyRepositoryProvider.overrideWithValue(CurrencyRepository(firestore: fs)),
        ]);
    await tester.runAsync(() => fs.collection('users').doc('u1').set({'displayName': 'Test', 'defaultCurrency': 'USD'}));

    final container = newSession();
    addTearDown(container.dispose);
    container.listen(authStateProvider, (_, __) {}); // keep the signed-in user alive
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: BalanceText(1234.5))),
    ));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(find.text('\$1,234.50'), findsOneWidget);

    final ok = await tester.runAsync(() => container.read(currencyProvider.notifier).setCurrency('INR'));
    expect(ok, isTrue);
    await tester.pump();
    expect(find.text('₹1,234.50'), findsOneWidget);
    expect(find.text('\$1,234.50'), findsNothing);
    final saved = await tester.runAsync(() => fs.collection('users').doc('u1').get());
    expect(saved!['defaultCurrency'], 'INR');
  });

  test('saved currency is restored in a fresh session', () async {
    final fs = FakeFirebaseFirestore();
    await fs.collection('users').doc('u1').set({'displayName': 'Test', 'defaultCurrency': 'INR'});
    final container = ProviderContainer(overrides: [
      authRepositoryProvider.overrideWithValue(FakeAuthRepository(FakeAuthRepository.verified)),
      currencyRepositoryProvider.overrideWithValue(CurrencyRepository(firestore: fs)),
    ]);
    addTearDown(container.dispose);
    container.listen(authStateProvider, (_, __) {});
    container.listen(currencyProvider, (_, __) {});
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(container.read(currencyProvider).code, 'INR');
    expect(container.read(currencyProvider).format(1234.5), '₹1,234.50');
  });

  test('bell badge counts only unread notifications', () async {
    final fs = FakeFirebaseFirestore();
    final notes = NotificationRepository(firestore: fs);
    final container = ProviderContainer(overrides: [
      authRepositoryProvider.overrideWithValue(FakeAuthRepository(FakeAuthRepository.verified)),
      notificationRepositoryProvider.overrideWithValue(notes),
    ]);
    addTearDown(container.dispose);
    container.listen(unreadNotificationCountProvider, (_, __) {});
    Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 100));
    await settle();
    expect(container.read(unreadNotificationCountProvider), 0); // empty → no red dot

    await notes.sendAll([
      const NotificationInput(toUid: 'u1', actorUid: 'u2', type: 'expense', entityId: 'e1', title: 'New expense', body: 'x'),
    ]);
    await settle();
    expect(container.read(unreadNotificationCountProvider), 1);

    final id = (await fs.collection('notifications').doc('u1').collection('items').get()).docs.single.id;
    await notes.markRead('u1', id);
    await settle();
    expect(container.read(unreadNotificationCountProvider), 0); // read → dot disappears
  });

  test('two payers: each participant owes each payer in proportion', () {
    ExpenseDoc doc(List<ExpensePayer> payers) => ExpenseDoc(
          id: 'e', groupId: null, groupName: 'Friends', description: 'Dinner', category: 'Food', amount: 90,
          splitType: 'equal', payers: payers,
          participants: const [
            ExpenseParticipant('a', 'A', 30), ExpenseParticipant('b', 'B', 30), ExpenseParticipant('c', 'C', 30),
          ],
          memberIds: const ['a', 'b', 'c'], createdBy: 'a', createdAt: DateTime(2026), deleted: false);
    // A paid 60, B paid 30 → C owes A 20 and B 10; B owes A 10 for the part A covered.
    final e = doc(const [ExpensePayer('a', 'A', 60), ExpensePayer('b', 'B', 30)]);
    final c = balanceService.pairwiseBalances('c', [e], const []);
    expect(c['a'], closeTo(-20, 0.001));
    expect(c['b'], closeTo(-10, 0.001));
    expect(e.paidBy('a') - e.shareOf('a'), 30);
  });

  testWidgets('add expense flow: details → who paid? → who was involved?, as separate screens', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final fs = FakeFirebaseFirestore();
    await tester.runAsync(() async {
      await fs.collection('friendships').doc('f1').set({
        'ownerUid': 'u1', 'friendUid': 'u2', 'friendName': 'Priya', 'friendEmail': 'p@x.com',
        'status': 'active', 'memberUids': ['u1', 'u2'],
      });
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(FakeAuthRepository.verified)),
        friendRepositoryProvider.overrideWithValue(FriendRepository(firestore: fs)),
        expenseRepositoryProvider.overrideWithValue(ExpenseRepository(firestore: fs, notifications: NotificationRepository(firestore: fs))),
        settlementRepositoryProvider.overrideWithValue(SettlementRepository(firestore: fs, notifications: NotificationRepository(firestore: fs))),
      ],
      child: MaterialApp(routes: Routes.table, home: Builder(builder: Routes.table[Routes.addExpense]!)),
    ));
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump();
      }
    }

    await settle();
    // Step 1 has no "paid by" controls any more.
    expect(find.text('Paid by'), findsNothing);
    expect(find.text('Multiple people'), findsNothing);
    await tester.enterText(find.byType(TextFormField).at(0), 'Dinner');
    await tester.enterText(find.byType(TextFormField).at(1), '90');
    await tester.tap(find.text('Next: who paid?'));
    await tester.pumpAndSettle();

    // Step 2: only about who paid.
    expect(find.text('Who paid the full bill?'), findsOneWidget);
    expect(find.text('Who was involved?'), findsNothing);
    await tester.tap(find.text('Multiple people'));
    await tester.pump();
    await tester.tap(find.byType(Checkbox).at(1)); // tick Priya as well
    await tester.pump();
    await tester.tap(find.text('Split evenly'));
    await tester.pump();
    expect(find.textContaining('matches the bill'), findsOneWidget);

    // Unbalanced payments cannot continue.
    final amountFields = find.byType(TextField);
    await tester.enterText(amountFields.at(amountFields.evaluate().length - 1), '10');
    await tester.pump();
    expect(find.textContaining('still to assign'), findsOneWidget);
    await tester.tap(find.text('Next: who was involved?'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Search people'), findsNothing);

    // Fix it and move on to step 3.
    await tester.tap(find.text('Split evenly'));
    await tester.pump();
    await tester.tap(find.text('Next: who was involved?'));
    await tester.pumpAndSettle();
    expect(find.text('Search people'), findsOneWidget);
    // Everyone who paid is already ticked: no need to select them again.
    expect(tester.widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, 'Priya')).value, isTrue);
    expect(find.text('Next: split (2)'), findsOneWidget);
  });

  testWidgets('forgot password for a Google email shows the Google notice and sends nothing', (tester) async {
    final auth = _ResetAuth();
    await tester.pumpWidget(ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(auth)],
      child: MaterialApp(home: Builder(builder: Routes.table[Routes.forgot]!)),
    ));
    await tester.enterText(find.byType(TextFormField), 'g@gmail.com');
    await tester.tap(find.text('Send reset link'));
    await tester.pumpAndSettle();
    expect(find.text(googleOnlyMessage), findsOneWidget);
    expect(find.text('Check your inbox'), findsNothing);
    expect(auth.sent, isEmpty);

    await tester.enterText(find.byType(TextFormField), 'normal@x.com');
    await tester.pump();
    expect(find.text(googleOnlyMessage), findsNothing); // notice clears when the email changes
    await tester.tap(find.text('Send reset link'));
    await tester.pumpAndSettle();
    expect(find.text('Check your inbox'), findsOneWidget);
    expect(auth.sent, ['normal@x.com']);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 31));
  });

  testWidgets('restored unverified session opens verify-email screen', (tester) async {
    await tester.pumpWidget(app(FakeAuthRepository(FakeAuthRepository.unverified)));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Verify your email'), findsOneWidget);
    expect(find.textContaining('a@b.com'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 61));
  });

  testWidgets('login validates input before calling auth', (tester) async {
    final auth = FakeAuthRepository();
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(auth));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(InkWell, 'Login').first);
    await tester.pumpAndSettle();
    expect(find.text('Enter your email, username, or mobile number'), findsOneWidget);
    expect(auth.signInCalls, 0);
  });

  testWidgets('login submits once, syncs profile, ignores double taps, and navigates home', (tester) async {
    final auth = FakeAuthRepository()..gate = Completer<void>();
    final profile = FakeProfileRepository();
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(auth, profile));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'a@b.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'Passw0rdX');
    await tester.tap(find.widgetWithText(InkWell, 'Login').first);
    await tester.pump();
    await tester.tap(find.byType(PrimaryButton).first, warnIfMissed: false);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    auth.gate!.complete();
    await tester.pumpAndSettle();
    expect(auth.signInCalls, 1);
    expect(profile.synced, ['u1']);
    expect(find.text('Total balance'), findsOneWidget);
  });

  testWidgets('login shows friendly error and stays on screen', (tester) async {
    final auth = FakeAuthRepository()..failWith = 'Incorrect email or password.';
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(auth));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'a@b.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass');
    await tester.tap(find.widgetWithText(InkWell, 'Login').first);
    await tester.pumpAndSettle();
    expect(find.text('Incorrect email or password.'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  // Renders every route on small and large phones to catch layout overflows.
  for (final size in const [Size(320, 568), Size(412, 915)]) {
    testWidgets('all screens render without overflow at $size', (tester) async {
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      for (final entry in Routes.table.entries) {
        if (entry.key == Routes.splash) continue;
        final fs = FakeFirebaseFirestore();
        await tester.pumpWidget(ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(FakeAuthRepository(FakeAuthRepository.unverified)),
            userProfileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
            friendRepositoryProvider.overrideWithValue(FriendRepository(firestore: fs)),
            groupRepositoryProvider.overrideWithValue(GroupRepository(firestore: fs)),
            expenseRepositoryProvider.overrideWithValue(ExpenseRepository(firestore: fs, notifications: NotificationRepository(firestore: fs))),
            settlementRepositoryProvider.overrideWithValue(SettlementRepository(firestore: fs, notifications: NotificationRepository(firestore: fs))),
            notificationRepositoryProvider.overrideWithValue(NotificationRepository(firestore: fs)),
          ],
          child: MaterialApp(home: Builder(builder: entry.value)),
        ));
        await tester.pump(const Duration(milliseconds: 1200));
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull, reason: entry.key);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 61));
      }
    });
  }
}

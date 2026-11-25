import 'dart:async';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/core/routes.dart';
import 'package:hello_world/widgets/app_widgets.dart';
import 'package:hello_world/main.dart';
import 'package:hello_world/models/app_user.dart';
import 'package:hello_world/providers/auth_providers.dart';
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
      uid: 'u1', email: 'a@b.com', displayName: 'Test User', emailVerified: true, usesPassword: true);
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
    await tester.tap(find.widgetWithText(InkWell, 'Sign in').first);
    await tester.pumpAndSettle();
    expect(find.text('Email is required'), findsOneWidget);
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
    await tester.tap(find.widgetWithText(InkWell, 'Sign in').first);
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
    await tester.tap(find.widgetWithText(InkWell, 'Sign in').first);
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

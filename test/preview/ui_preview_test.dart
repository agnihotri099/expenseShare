// Renders key screens to PNGs for design review: flutter test test/preview/ui_preview_test.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/core/theme.dart';
import 'package:hello_world/main.dart';
import 'package:hello_world/providers/theme_provider.dart';
import 'package:hello_world/core/routes.dart';
import 'package:hello_world/screens/expense_screens.dart' show AddExpenseArgs;
import 'package:hello_world/models/models.dart';
import 'package:hello_world/providers/auth_providers.dart';
import 'package:hello_world/providers/data_providers.dart';
import 'package:hello_world/services/expense_repository.dart';
import 'package:hello_world/services/friend_repository.dart';
import 'package:hello_world/services/group_repository.dart';
import 'package:hello_world/services/notification_repository.dart';
import 'package:hello_world/services/settlement_repository.dart';
import 'package:hello_world/services/user_profile_repository.dart';
import 'package:material_ui/material_ui.dart';
import '../widget_test.dart' show FakeAuthRepository, FakeProfileRepository;

Future<void> _font(String family, List<String> paths) async {
  final l = FontLoader(family);
  for (final p in paths) {
    l.addFont(Future.value(ByteData.view(File(p).readAsBytesSync().buffer)));
  }
  await l.load();
}

Widget _app(FakeAuthRepository auth, {bool data = false, ThemeMode? mode}) {
  final fs = FakeFirebaseFirestore();
  return ProviderScope(
    overrides: [
      if (mode != null) themeModeProvider.overrideWith(() => _FixedMode(mode)),
      if (data) ...[
        friendsProvider.overrideWith((ref) => const AsyncValue.data([
              Person('f1', 'Aarav Mehta', 'a@x.com', 1240.50),
              Person('f2', 'Isha Rao', 'i@x.com', -318.00),
              Person('f3', 'Kabir Shah', 'k@x.com', 86.25),
            ])),
        groupsProvider.overrideWith((ref) => AsyncValue.data([
              Group('g1', 'Goa Trip', 'Trip', const [Person('f1', 'Aarav', '', 0), Person('f2', 'Isha', '', 0)], 904.50),
              Group('g2', 'Flat 402', 'Home', const [Person('f3', 'Kabir', '', 0)], -318.00),
            ])),
        myExpensesUiProvider.overrideWith((ref) => const AsyncValue.data([
              Expense('e1', 'Beach shack dinner', 'Food', 2480, 'You', '28 Nov', 'Goa Trip', 620, yourPaid: 2480),
              Expense('e2', 'Electricity bill', 'Utilities', 3180, 'Isha', '26 Nov', 'Flat 402', 795),
              Expense('e3', 'Cab to airport', 'Transport', 1200, 'You', '24 Nov', 'Goa Trip', 300, yourPaid: 1200),
            ])),
        unreadNotificationCountProvider.overrideWith((ref) => 2),
      ],
      authRepositoryProvider.overrideWithValue(auth),
      userProfileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
      friendRepositoryProvider.overrideWithValue(FriendRepository(firestore: fs)),
      groupRepositoryProvider.overrideWithValue(GroupRepository(firestore: fs)),
      expenseRepositoryProvider.overrideWithValue(ExpenseRepository(firestore: fs, notifications: NotificationRepository(firestore: fs))),
      settlementRepositoryProvider.overrideWithValue(SettlementRepository(firestore: fs, notifications: NotificationRepository(firestore: fs))),
      notificationRepositoryProvider.overrideWithValue(NotificationRepository(firestore: fs)),
    ],
    child: const ExpenseShareApp(),
  );
}

class _FixedMode extends ThemeModeController {
  _FixedMode(this.m);
  final ThemeMode m;
  @override
  ThemeMode build() => m;
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const out = '/tmp/claude-1000/-home-rishabh-Documents-flutter/af92f15d-ce52-4fe6-9f90-7aa319a98420/scratchpad/shots';

  Future<void> shot(WidgetTester t, String name) async {
    final boundary = t.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
    final img = await t.runAsync(() => boundary.toImage(pixelRatio: 1.5));
    final bytes = await t.runAsync(() => img!.toByteData(format: ui.ImageByteFormat.png));
    Directory(out).createSync(recursive: true);
    File('$out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  }

  setUpAll(() async {
    await _font('Manrope', ['/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf']);
    await _font('Roboto', ['/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf']);
    await _font('MaterialIcons', ['build/unit_test_assets/fonts/MaterialIcons-Regular.otf']);
  });

  Future<void> setup(WidgetTester t) async {
    binding.platformDispatcher.views.first.physicalSize = const Size(390 * 3, 844 * 3);
    binding.platformDispatcher.views.first.devicePixelRatio = 3;
    addTearDown(() => binding.platformDispatcher.views.first.resetPhysicalSize());
  }

  Future<void> settle(WidgetTester t) async {
    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(seconds: 1));
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pump(const Duration(milliseconds: 400));
  }

  testWidgets('preview auth flow', (t) async {
    await setup(t);
    await t.pumpWidget(_app(FakeAuthRepository()));
    await settle(t);
    await shot(t, 'onboarding');
    await t.tap(find.text('Skip'));
    await settle(t);
    await shot(t, 'login');
  });

  testWidgets('preview home + tabs', (t) async {
    await setup(t);
    await t.pumpWidget(_app(FakeAuthRepository(FakeAuthRepository.verified), data: true));
    await settle(t);
    await shot(t, 'home_data');
    for (final tab in ['Groups', 'Friends', 'Profile']) {
      await t.tap(find.text(tab).last);
      await t.pump(const Duration(seconds: 1));
      await shot(t, 'tab_${tab.toLowerCase()}');
    }
  });

  testWidgets('preview secondary screens', (t) async {
    await setup(t);
    await t.pumpWidget(_app(FakeAuthRepository(FakeAuthRepository.verified), data: true));
    await settle(t);
    final nav = Navigator.of(t.element(find.byType(Scaffold).first));
    final group = Group('g1', 'Goa Trip', 'Trip', const [Person('f1', 'Aarav', '', 0), Person('f2', 'Isha', '', 0)], 904.50);
    final routes = <String, (String, Object?)>{
      'groupdetail': (Routes.groupDetails, group),
      'creategroup': (Routes.createGroup, null),
      'addexpense': (Routes.addExpense, const AddExpenseArgs()),
      'settleup': (Routes.settleUp, null),
      'balances': (Routes.balances, null),
      'history': (Routes.history, null),
      'reports': (Routes.reports, null),
      'settings': (Routes.settings, null),
    };
    for (final e in routes.entries) {
      nav.pushNamed(e.value.$1, arguments: e.value.$2);
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(milliseconds: 600));
      await shot(t, 'screen_${e.key}');
      nav.pop();
      await t.pump(const Duration(milliseconds: 600));
    }
  });

  testWidgets('preview signup + forgot', (t) async {
    await setup(t);
    await t.pumpWidget(_app(FakeAuthRepository()));
    await settle(t);
    final nav = Navigator.of(t.element(find.byType(Scaffold).first));
    for (final e in {'signup': Routes.signup, 'forgot': Routes.forgot}.entries) {
      nav.pushNamed(e.value);
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(milliseconds: 600));
      await shot(t, 'screen_${e.key}');
      nav.pop();
      await t.pump(const Duration(milliseconds: 600));
    }
  });

  testWidgets('preview dark', (t) async {
    await setup(t);
    await t.pumpWidget(_app(FakeAuthRepository(FakeAuthRepository.verified), data: true, mode: ThemeMode.dark));
    await settle(t);
    await shot(t, 'dark_home');
    for (final tab in ['Groups', 'Friends', 'Profile']) {
      await t.tap(find.text(tab).last);
      await t.pump(const Duration(seconds: 1));
      await shot(t, 'dark_tab_${tab.toLowerCase()}');
    }
    final nav = Navigator.of(t.element(find.byType(Scaffold).first));
    final group = Group('g1', 'Goa Trip', 'Trip', const [Person('f1', 'Aarav', '', 0), Person('f2', 'Isha', '', 0)], 904.50);
    final routes = <String, (String, Object?)>{
      'groupdetail': (Routes.groupDetails, group),
      'creategroup': (Routes.createGroup, null),
      'addexpense': (Routes.addExpense, const AddExpenseArgs()),
      'settleup': (Routes.settleUp, null),
      'balances': (Routes.balances, null),
      'history': (Routes.history, null),
      'reports': (Routes.reports, null),
      'settings': (Routes.settings, null),
    };
    for (final e in routes.entries) {
      nav.pushNamed(e.value.$1, arguments: e.value.$2);
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(milliseconds: 600));
      await shot(t, 'dark_${e.key}');
      nav.pop();
      await t.pump(const Duration(milliseconds: 600));
    }
  });

  testWidgets('preview dark auth', (t) async {
    await setup(t);
    await t.pumpWidget(_app(FakeAuthRepository(), mode: ThemeMode.dark));
    await settle(t);
    await shot(t, 'dark_onboarding');
    await t.tap(find.text('Skip'));
    await settle(t);
    await shot(t, 'dark_login');
  });

  testWidgets('preview home empty', (t) async {
    await setup(t);
    await t.pumpWidget(_app(FakeAuthRepository(FakeAuthRepository.verified)));
    await settle(t);
    await shot(t, 'home_empty');
    expect(AppColors.primary, isNotNull);
  });
}

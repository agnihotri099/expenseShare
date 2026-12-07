import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/core/routes.dart';
import 'package:hello_world/core/theme.dart';
import 'package:hello_world/main.dart';
import 'package:hello_world/providers/auth_providers.dart';
import 'package:hello_world/providers/data_providers.dart';
import 'package:hello_world/providers/theme_provider.dart';
import 'package:hello_world/services/expense_repository.dart';
import 'package:hello_world/services/friend_repository.dart';
import 'package:hello_world/services/group_repository.dart';
import 'package:hello_world/services/notification_repository.dart';
import 'package:hello_world/services/settlement_repository.dart';
import 'package:hello_world/services/user_profile_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'widget_test.dart' show FakeAuthRepository, FakeProfileRepository;

Widget _app(FakeFirebaseFirestore fs) => ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(FakeAuthRepository.verified)),
        userProfileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        themeRepositoryProvider.overrideWithValue(ThemeRepository(firestore: fs)),
        friendRepositoryProvider.overrideWithValue(FriendRepository(firestore: fs)),
        groupRepositoryProvider.overrideWithValue(GroupRepository(firestore: fs)),
        expenseRepositoryProvider.overrideWithValue(ExpenseRepository(firestore: fs, notifications: NotificationRepository(firestore: fs))),
        settlementRepositoryProvider.overrideWithValue(SettlementRepository(firestore: fs, notifications: NotificationRepository(firestore: fs))),
        notificationRepositoryProvider.overrideWithValue(NotificationRepository(firestore: fs)),
      ],
      child: const ExpenseShareApp(),
    );

Brightness _brightness(WidgetTester t) => Theme.of(t.element(find.byType(Scaffold).first)).brightness;

/// Theme changes animate (AnimatedTheme): one pump starts it, the second finishes it.
Future<void> _settleTheme(WidgetTester t) async {
  await t.pump(const Duration(milliseconds: 50));
  await t.pump(const Duration(milliseconds: 500));
}

Future<void> _openSettings(WidgetTester t) async {
  // Wait for splash -> home so the splash's replace-navigation can't clobber ours.
  for (var i = 0; i < 30 && find.text('Total balance').evaluate().isEmpty; i++) {
    await t.pump(const Duration(milliseconds: 500));
  }
  expect(find.text('Total balance'), findsOneWidget);
  navigatorKey.currentState!.pushNamed(Routes.settings);
  await t.pump(const Duration(milliseconds: 100));
  await t.pump(const Duration(seconds: 1));
  await t.pump(const Duration(seconds: 1));
  expect(find.text('Dark'), findsOneWidget);
}

void main() {
  tearDown(() => AppColors.dark = false);

  testWidgets('Appearance: Dark applies the dark theme, persists, and Light reverts', (t) async {
    final fs = FakeFirebaseFirestore();
    await t.runAsync(() => fs.collection('users').doc('u1').set({'displayName': 'Test'}));
    await t.pumpWidget(_app(fs));
    await _openSettings(t);
    expect(_brightness(t), Brightness.light);
    expect(AppColors.dark, isFalse);

    await t.tap(find.text('Dark'));
    await _settleTheme(t);
    expect(_brightness(t), Brightness.dark);
    expect(AppColors.dark, isTrue);
    expect(AppColors.bg, AppColors.night);
    final saved = await t.runAsync(() => fs.collection('users').doc('u1').get());
    expect(saved!.data()!['themeMode'], 'dark');

    await t.tap(find.text('Light'));
    await _settleTheme(t);
    expect(_brightness(t), Brightness.light);
    expect(AppColors.dark, isFalse);
    final saved2 = await t.runAsync(() => fs.collection('users').doc('u1').get());
    expect(saved2!.data()!['themeMode'], 'light');
  });

  testWidgets('Appearance: System follows the device brightness live', (t) async {
    final fs = FakeFirebaseFirestore();
    await t.runAsync(() => fs.collection('users').doc('u1').set({'displayName': 'Test'}));
    t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    await t.pumpWidget(_app(fs));
    await _openSettings(t);
    // Default is System, so a dark device renders dark.
    expect(_brightness(t), Brightness.dark);

    t.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await _settleTheme(t);
    expect(_brightness(t), Brightness.light);

    // Explicit Dark ignores the device; switching back to System follows it again.
    await t.tap(find.text('Dark'));
    await _settleTheme(t);
    expect(_brightness(t), Brightness.dark);
    await t.tap(find.text('System'));
    await _settleTheme(t);
    expect(_brightness(t), Brightness.light);
    final saved = await t.runAsync(() => fs.collection('users').doc('u1').get());
    expect(saved!.data()!['themeMode'], 'system');
  });

  testWidgets('saved Dark choice is restored in a fresh session', (t) async {
    final fs = FakeFirebaseFirestore();
    await t.runAsync(() => fs.collection('users').doc('u1').set({'displayName': 'Test', 'themeMode': 'dark'}));
    await t.pumpWidget(_app(fs));
    await t.pump(const Duration(seconds: 3));
    await _settleTheme(t);
    expect(_brightness(t), Brightness.dark);
  });
}

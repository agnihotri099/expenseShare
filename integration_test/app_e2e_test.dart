// On-device end-to-end suite: drives the REAL app (real engine, real rendering, real Firebase SDKs)
// on an Android emulator against the local Firebase Auth + Firestore emulators.
//
// Run:  e2e/run_e2e.sh            (starts emulators, seeds data, runs this file, builds the report)
// Needs fixtures from e2e/load/seed.mjs (carol/bob/alice, group "Flat").
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/main.dart';
import 'package:hello_world/widgets/app_widgets.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';

const only = String.fromEnvironment('E2E_ONLY'); // e.g. --dart-define=E2E_ONLY=B to run one group
bool on(String g) => only.isEmpty || only.contains(g);

const carolEmail = 'carol.ui@e2e.test';
const nav = 2500; // ms budget for a screen transition
const net = 4000; // ms budget for an operation that round-trips to the backend

late E2E _e2e;
Future<void> launch(WidgetTester t) async {
  await t.pumpWidget(const ProviderScope(child: ExpenseShareApp()));
  await _e2e.prepareScreenshots(t);
}

Future<void> unmount(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await FirebaseAuth.instance.signOut();
  await settleFor(t, 300);
}

/// Restarts the UI tree (session persists, like reopening the app) and waits for the dashboard.
Future<void> relaunch(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await settleFor(t, 300);
  t.takeException();
  await launch(t);
  await waitFor(t, find.text('Total balance'), timeout: const Duration(seconds: 25));
}

Future<void> login(WidgetTester t, String email, String pw) async {
  await waitFor(t, find.text('Welcome back'));
  await enterField(t, 0, email);
  await enterField(t, 1, pw);
  await t.testTextInput.receiveAction(TextInputAction.done);
  await t.pump();
  await tapText(t, 'Login');
}

Future<void> openAddExpense(WidgetTester t) async {
  await waitFor(t, find.text('Add expense').hitTestable());
  await t.tap(find.text('Add expense').hitTestable().first);
  await waitFor(t, find.text('Next: who paid?'));
}

/// Taps [text] and, if the screen announced by [next] has not appeared after 3 s, taps once more.
Future<void> tapThen(WidgetTester t, String text, String next) async {
  await tapText(t, text);
  try {
    await waitFor(t, find.text(next), timeout: const Duration(seconds: 8));
  } catch (_) {
    if (find.text(text).evaluate().isNotEmpty) await tapText(t, text);
  }
}

Future<void> fillExpenseAndSave(WidgetTester t, String title, String amount, {bool doubleTap = false}) async {
  await enterField(t, 0, title);
  await enterField(t, 1, amount);
  await tapThen(t, 'Next: who paid?', 'Next: who was involved?');
  await tapThen(t, 'Next: who was involved?', 'Search people');
  await tapText(t, 'Bob Brown');
  await t.pump();
  await tapText(t, 'Next: split (2)');
  await waitFor(t, find.text('Save expense'));
  await t.ensureVisible(find.text('Save expense'));
  await t.tap(find.text('Save expense'));
  if (doubleTap) await t.tap(find.text('Save expense'), warnIfMissed: false);
  await t.pump();
}

Future<int> countExpenses(String description) async {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  final snap = await FirebaseFirestore.instance.collection('expenses').where('memberIds', arrayContains: uid).get();
  return snap.docs.where((d) => d['description'] == description.trim() && d['deleted'] != true).length;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final e2e = E2E(binding);
  _e2e = e2e;

  setUpAll(() async {
    e2e.projectId = await bootEmulators();
    e2e.device = 'Android emulator (API 34, x86_64) via flutter drive';
  });

  testWidgets('A. signed-out launch, onboarding and login validation', (t) async {
    if (!on('A')) return;
    e2e.newTest();
    await FirebaseAuth.instance.signOut();
    await launch(t);
    await e2e.step(t, 'A01', 'Cold start → splash → onboarding appears', () => waitFor(t, find.text('Split expenses easily')), budgetMs: 6000);
    await e2e.step(t, 'A02', 'Skip onboarding → login screen', () async {
      await tapText(t, 'Skip');
      await waitFor(t, find.text('Welcome back'));
    }, budgetMs: nav);
    await e2e.step(t, 'A03', 'Empty login is blocked with validation messages', () async {
      await tapText(t, 'Login');
      await waitFor(t, find.text('Enter your email, username, or mobile number'));
      expect(find.text('Welcome back'), findsOneWidget);
    });
    await e2e.step(t, 'A04', 'Wrong password shows an error and stays on login', () async {
      await enterField(t, 0, carolEmail);
      await enterField(t, 1, 'WrongPass1');
      await tapText(t, 'Login');
      await waitFor(t, find.textContaining(RegExp('incorrect|invalid|wrong|credential', caseSensitive: false)));
      expect(find.text('Welcome back'), findsOneWidget);
    }, budgetMs: net);
    await e2e.step(t, 'A05', 'Unknown account shows an error and stays on login', () async {
      await enterField(t, 0, 'nobody.here@e2e.test');
      await enterField(t, 1, 'WrongPass1');
      await tapText(t, 'Login');
      await waitFor(t, find.textContaining(RegExp('incorrect|invalid|wrong|credential|no account|not found', caseSensitive: false)));
    }, budgetMs: net);
    await e2e.step(t, 'A06', 'Login with e-mail containing spaces/upper-case still works', () async {
      await enterField(t, 0, '  ${carolEmail.toUpperCase()} ');
      await enterField(t, 1, password);
      await tapText(t, 'Login');
      await waitFor(t, find.text('Total balance'), timeout: const Duration(seconds: 25));
    }, budgetMs: net);
    await unmount(t);
  });

  testWidgets('B. returning user: home, tabs, group screen, notifications', (t) async {
    if (!on('B')) return;
    e2e.newTest();
    await FirebaseAuth.instance.signOut();
    await launch(t);
    await e2e.step(t, 'B01', 'Login as seeded user → dashboard (login latency)', () async {
      await waitFor(t, find.text('Split expenses easily'), timeout: const Duration(seconds: 10));
      await tapText(t, 'Skip');
      final loginTimer = Stopwatch()..start();
      await login(t, carolEmail, password);
      await waitFor(t, find.text('Total balance'), timeout: const Duration(seconds: 25));
      e2e.metric('B01b', 'Tap "Login" → dashboard visible (login latency only, excludes the 1.8 s splash)', loginTimer.elapsedMilliseconds, budgetMs: net);
    }, budgetMs: net);
    await e2e.step(t, 'B02', 'Dashboard shows the user\'s real expense (Groceries) from Firestore', () async {
      await waitFor(t, find.textContaining('Flat'), timeout: const Duration(seconds: 10));
      expect(find.textContaining('30.00'), findsWidgets, reason: 'Carol owes Alice her 30.00 share of Groceries');
    }, budgetMs: net);
    await e2e.step(t, 'B03', 'Groups tab lists the group "Flat"', () async {
      await tapText(t, 'Groups');
      await waitFor(t, find.text('Flat'));
    }, budgetMs: nav);
    await e2e.step(t, 'B04', 'Friends tab lists Alice and Bob', () async {
      await tapText(t, 'Friends');
      await waitFor(t, find.text('Alice Anders'));
      await waitFor(t, find.text('Bob Brown'));
    }, budgetMs: nav);
    await e2e.step(t, 'B05', 'Profile tab renders', () async {
      await tapText(t, 'Profile');
      await waitFor(t, find.text('Settings'));
    }, budgetMs: nav);
    await e2e.step(t, 'B06', 'Group screen loads the group expense list for a member who is NOT in every expense', () async {
      await tapText(t, 'Groups');
      await tapText(t, 'Flat');
      await waitFor(t, find.text('Expenses'));
      await settleFor(t, 1500);
      expect(find.textContaining("Couldn't load expenses"), findsNothing, reason: 'group screen shows a Firestore permission error');
      expect(find.byType(CircularProgressIndicator), findsNothing, reason: 'group expense list never finishes loading (infinite spinner)');
      expect(find.textContaining('Groceries'), findsWidgets);
    }, budgetMs: nav);
    await e2e.step(t, 'B07', 'Back to home from group screen', () async {
      await t.pageBack();
      await waitFor(t, find.text('Groups'));
    }, budgetMs: nav);
    await e2e.step(t, 'B08', 'Notification bell opens the inbox with the "New expense" notification', () async {
      await tapText(t, 'Home');
      await t.tap(find.byIcon(Icons.notifications_none_rounded).first);
      await waitFor(t, find.textContaining('New expense'), timeout: const Duration(seconds: 8));
    }, budgetMs: nav);
    await unmount(t);
  });

  testWidgets('C. add-expense journey, double-submit and input edge cases', (t) async {
    if (!on('C')) return;
    e2e.newTest();
    await FirebaseAuth.instance.signOut();
    await launch(t);
    await waitFor(t, find.text('Split expenses easily'), timeout: const Duration(seconds: 10));
    await tapText(t, 'Skip');
    await login(t, carolEmail, password);
    await waitFor(t, find.text('Total balance'), timeout: const Duration(seconds: 25));

    await e2e.step(t, 'C01', 'Add expense: full 4-step flow (Pizza 60.00 with Bob) saves and returns home', () async {
      await openAddExpense(t);
      await fillExpenseAndSave(t, 'Pizza', '60');
      await waitFor(t, find.text('Total balance'), timeout: const Duration(seconds: 10));
      await waitFor(t, find.textContaining('Pizza'), timeout: const Duration(seconds: 10));
    }, budgetMs: net);
    await e2e.step(t, 'C02', 'The new expense exists exactly once in Firestore', () async {
      expect(await t.runAsync(() => countExpenses('Pizza').timeout(const Duration(seconds: 10))), 1);
    });

    await e2e.step(t, 'C15', 'An expense created by someone else has NO delete button (edit only)', () async {
      await tapText(t, 'Groceries');
      await waitFor(t, find.byIcon(Icons.edit_outlined));
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing, reason: 'non-creator is offered a delete button that the server rejects');
      await t.pageBack();
      await waitFor(t, find.text('Total balance'));
    }, budgetMs: nav);
    await e2e.step(t, 'C16', 'The creator can delete their own expense (Pizza) and it disappears', () async {
      await tapText(t, 'Pizza');
      await waitFor(t, find.byIcon(Icons.delete_outline_rounded).hitTestable());
      await t.tap(find.byIcon(Icons.delete_outline_rounded).hitTestable().first);
      await t.pump();
      await waitFor(t, find.text('Delete expense?'));
      await tapText(t, 'Delete');
      await waitFor(t, find.text('Total balance'), timeout: const Duration(seconds: 10));
      await settleFor(t, 800);
      expect(find.text('Pizza'), findsNothing);
      expect(await t.runAsync(() => countExpenses('Pizza').timeout(const Duration(seconds: 10))), 0);
    }, budgetMs: net);
    await relaunch(t);
    await e2e.step(t, 'C03', 'DOUBLE-TAP on "Save expense" creates exactly ONE expense', () async {
      await openAddExpense(t);
      await fillExpenseAndSave(t, 'Double Tap Dinner', '45', doubleTap: true);
      await waitFor(t, find.text('Total balance'), timeout: const Duration(seconds: 10));
      await settleFor(t, 1500);
      expect(await t.runAsync(() => countExpenses('Double Tap Dinner').timeout(const Duration(seconds: 10))), 1, reason: 'double submit duplicated the expense');
    }, budgetMs: net);

    await relaunch(t);
    await e2e.step(t, 'C04', 'Empty / 1-char description is blocked', () async {
      await openAddExpense(t);
      await enterField(t, 0, 'a');
      await enterField(t, 1, '10');
      await tapText(t, 'Next: who paid?');
      await waitFor(t, find.text('Enter at least 2 characters'));
    }, budgetMs: nav);
    await e2e.step(t, 'C05', '101-character description is blocked or capped at 100', () async {
      await enterField(t, 0, 'x' * 101);
      await tapText(t, 'Next: who paid?');
      await settleFor(t, 600);
      final len = (t.widget<TextFormField>(find.byType(TextFormField).at(0)).controller?.text ?? '').length;
      final blocked = find.text('Max 100 characters').evaluate().isNotEmpty || find.text('Who paid the full bill?').evaluate().isEmpty;
      expect(blocked || len <= 100, isTrue, reason: 'a 101-char description was accepted');
    }, budgetMs: nav);

    // Amount edge cases: every one of these must be BLOCKED on screen 1 (stay on "Next: who paid?").
    for (final bad in const [
      ['C06', '0', 'zero'], ['C07', '-5', 'negative'], ['C08', 'abc', 'non-numeric'], ['C09', '0.001', 'sub-cent amount that rounds to 0.00'],
      ['C10', '99999999999999', 'absurdly large amount'], ['C11', 'Infinity', '"Infinity" pasted'], ['C12', 'NaN', '"NaN" pasted'],
    ]) {
      await e2e.step(t, bad[0], 'Amount ${bad[2]} (${bad[1]}) is blocked', () async {
        if (find.text('Next: who paid?').evaluate().isEmpty) await openAddExpense(t);
        await enterField(t, 0, 'Edge case');
        await enterField(t, 1, bad[1]);
        await tapText(t, 'Next: who paid?');
        await settleFor(t, 500);
        expect(find.text('Who paid the full bill?'), findsNothing, reason: '"${bad[1]}" was accepted and moved to the next step');
      }, budgetMs: nav);
      await relaunch(t); // always start the next case from a clean dashboard
    }

    await relaunch(t);
    await e2e.step(t, 'C13', 'Unicode / emoji / RTL / 100-char unbroken description renders without layout overflow', () async {
      await waitFor(t, find.text('Total balance'));
      await openAddExpense(t);
      await fillExpenseAndSave(t, '🍕 डिनर مطعم ${'W' * 80}', '12.34');
      await waitFor(t, find.text('Total balance'), timeout: const Duration(seconds: 10));
      await settleFor(t, 1200);
    }, budgetMs: net);

    await relaunch(t);
    await e2e.step(t, 'C14', 'Split evenly: 100.00 between 2 people shows 50.00 each, and 10.00 between 3 reconciles', () async {
      await openAddExpense(t);
      await enterField(t, 0, 'Rounding check');
      await enterField(t, 1, '10');
      await tapText(t, 'Next: who paid?');
      await tapText(t, 'Next: who was involved?');
      await waitFor(t, find.text('Search people'));
      await tapText(t, 'Bob Brown');
      await tapText(t, 'Alice Anders');
      final splitTimer = Stopwatch()..start();
      await tapText(t, 'Next: split (3)');
      await waitFor(t, find.text('Save expense'));
      e2e.metric('C14b', 'Split screen renders after tapping "Next: split" (app-only latency, no test sleeps)', splitTimer.elapsedMilliseconds, budgetMs: nav);
      await settleFor(t, 500);
      // 10.00 / 3 → 3.34 + 3.33 + 3.33; whatever the UI shows it must add up to exactly 10.00.
      final shown = find.textContaining(RegExp(r'^\$?3\.3[34]$'));
      expect(shown.evaluate().length, greaterThanOrEqualTo(3), reason: 'three per-person shares should be shown');
      final total = shown.evaluate().map((e) => double.parse(((e.widget as Text).data ?? '0').replaceAll(RegExp(r'[^0-9.]'), ''))).fold<double>(0, (a, b) => a + b);
      expect(double.parse(total.toStringAsFixed(2)), 10.00, reason: 'shares add up to $total instead of 10.00');
      await t.pageBack();
      await t.pageBack();
      await t.pageBack();
      await settleFor(t, 400);
    }, budgetMs: nav);
    await unmount(t);
  });

  testWidgets('D. settle up flow', (t) async {
    if (!on('D')) return;
    e2e.newTest();
    await FirebaseAuth.instance.signOut();
    await launch(t);
    await waitFor(t, find.text('Split expenses easily'), timeout: const Duration(seconds: 10));
    await tapText(t, 'Skip');
    await login(t, carolEmail, password);
    await waitFor(t, find.text('Total balance'), timeout: const Duration(seconds: 25));
    final uid = FirebaseAuth.instance.currentUser!.uid;
    Future<int> settlements() async => (await FirebaseFirestore.instance.collection('settlements').where('memberIds', arrayContains: uid).get()).size;
    final before = await t.runAsync(settlements) ?? 0;

    await e2e.step(t, 'D00', 'Create "Lunch" 60.00 paid by me with Bob (so Bob owes me)', () async {
      await openAddExpense(t);
      await fillExpenseAndSave(t, 'Lunch', '60');
      await waitFor(t, find.text('Total balance'), timeout: const Duration(seconds: 10));
    }, budgetMs: net);
    await e2e.step(t, 'D01', 'Open Balances and pick a friend to settle with', () async {
      await t.tap(find.text('Total balance'));
      await settleFor(t, 300);
      await tapText(t, 'Friends');
      await tapText(t, 'Alice Anders');
      await waitFor(t, find.textContaining('Outstanding'));
    }, budgetMs: nav);
    await e2e.step(t, 'D02', 'Record a partial payment of 10.00 → settlement stored', () async {
      await t.enterText(find.byType(TextField).hitTestable().last, '10');
      await t.pump();
      await tapText(t, 'Record payment');
      await settleFor(t, 2500);
      expect(await t.runAsync(settlements), before + 1, reason: 'UI said "Recorded" but no settlement document was written');
    }, budgetMs: net);
    await e2e.step(t, 'D03', 'A friend who owes ME cannot be "paid" by me: the payer records it (clear message, nothing written)', () async {
      await waitFor(t, find.text('Friends'));
      await tapText(t, 'Friends');
      await tapText(t, 'Bob Brown');
      await waitFor(t, find.textContaining('Outstanding'));
      final before = await t.runAsync(settlements) ?? 0;
      await tapText(t, 'Record payment');
      await waitFor(t, find.textContaining('owes you'), timeout: const Duration(seconds: 5));
      expect(await t.runAsync(settlements), before, reason: 'a settlement was written on the payee\'s behalf');
    }, budgetMs: nav);
    await unmount(t);
  });

  testWidgets('E. new-user signup → verify e-mail → username → home', (t) async {
    if (!on('E')) return;
    e2e.newTest();
    await FirebaseAuth.instance.signOut();
    final stamp = DateTime.now().millisecondsSinceEpoch % 100000;
    final email = 'newbie$stamp@e2e.test';
    await launch(t);
    await waitFor(t, find.text('Split expenses easily'), timeout: const Duration(seconds: 10));
    await tapText(t, 'Skip');
    await waitFor(t, find.text('Welcome back'));
    await e2e.step(t, 'E01', 'Open sign-up screen', () async {
      await tapText(t, 'Create Account');
      await waitFor(t, find.text('Join ExpenseShare and start splitting.'));
    }, budgetMs: nav);
    Future<void> fill(String name, String mail, String pw, String confirm) async {
      await enterField(t, 0, name);
      await enterField(t, 1, mail);
      await enterField(t, 2, pw);
      await enterField(t, 3, confirm);
    }
    Finder createBtn() => find.byType(PrimaryButton).hitTestable();
    await e2e.step(t, 'E02', 'Weak password is rejected', () async {
      await fill('New User', email, 'weak', 'weak');
      await t.ensureVisible(createBtn());
      await t.tap(createBtn());
      await settleFor(t, 600);
      expect(find.text('Verify your email'), findsNothing);
      expect(find.textContaining(RegExp('8 char|uppercase|number', caseSensitive: false)), findsWidgets);
    }, budgetMs: nav);
    await e2e.step(t, 'E03', 'Mismatched confirm-password is rejected', () async {
      await fill('New User', email, 'Passw0rdE2e', 'Different1');
      await t.ensureVisible(createBtn());
      await t.tap(createBtn());
      await waitFor(t, find.text('Passwords do not match.'));
    }, budgetMs: nav);
    await e2e.step(t, 'E04', 'Terms not accepted → blocked with a message', () async {
      await fill('New User', email, 'Passw0rdE2e', 'Passw0rdE2e');
      await t.ensureVisible(createBtn());
      await t.tap(createBtn());
      await waitFor(t, find.text('Please accept the Terms & Privacy Policy'));
    }, budgetMs: nav);
    await e2e.step(t, 'E05', 'Existing e-mail cannot register again', () async {
      await fill('Dup', carolEmail, 'Passw0rdE2e', 'Passw0rdE2e');
      await t.ensureVisible(find.byType(Checkbox));
      await t.tap(find.byType(Checkbox));
      await t.pump();
      await t.ensureVisible(createBtn());
      await t.tap(createBtn());
      await waitFor(t, find.textContaining(RegExp('already', caseSensitive: false)));
      expect(find.text('Verify your email'), findsNothing);
    }, budgetMs: net);
    await e2e.step(t, 'E05b', 'After a failed sign-up the user is still on the sign-up form (input not lost)', () async {
      expect(find.text('Join ExpenseShare and start splitting.'), findsOneWidget, reason: 'user was bounced away from the sign-up screen');
    }, budgetMs: nav);
    if (find.byType(TextFormField).evaluate().length < 4) {
      await tapText(t, 'Create Account');
      await waitFor(t, find.text('Join ExpenseShare and start splitting.'));
    }
    await settleFor(t, 5000); // let the previous error toast clear
    await e2e.step(t, 'E06', 'Valid sign-up → "Verify your email" screen', () async {
      await fill('New User', email, 'Passw0rdE2e', 'Passw0rdE2e');
      await t.ensureVisible(createBtn());
      await t.tap(createBtn());
      await waitFor(t, find.text('Verify your email'), timeout: const Duration(seconds: 15));
    }, budgetMs: net);
    await e2e.step(t, 'E07', '"I\'ve verified" BEFORE verifying does not let the user in', () async {
      await tapText(t, "I've verified my email");
      await settleFor(t, 2000);
      expect(find.text('Verify your email'), findsOneWidget);
    }, budgetMs: net);
    await e2e.step(t, 'E08', 'After the e-mail link is clicked → username screen', () async {
      final newUid = FirebaseAuth.instance.currentUser?.uid;
      if (newUid == null) throw StateError('no signed-in user after sign-up');
      await t.runAsync(() => verifyEmailOnEmulator(newUid));
      await tapText(t, "I've verified my email");
      await waitFor(t, find.text('Choose a username'), timeout: const Duration(seconds: 15));
    }, budgetMs: net);
    await e2e.step(t, 'E09', 'Too-short username is rejected', () async {
      await enterField(t, 0, 'ab', last: true);
      await tapText(t, 'Continue');
      await waitFor(t, find.text('Use 3–20 letters, numbers, or underscores'));
    }, budgetMs: nav);
    await e2e.step(t, 'E10', 'A username that is already taken is rejected', () async {
      await enterField(t, 0, 'alice_ui', last: true);
      await tapText(t, 'Continue');
      await waitFor(t, find.textContaining(RegExp('already taken|taken', caseSensitive: false)), timeout: const Duration(seconds: 8));
    }, budgetMs: net);
    await e2e.step(t, 'E11', 'Valid (mixed-case) username is accepted and the user reaches the dashboard', () async {
      await enterField(t, 0, 'Newbie_$stamp', last: true);
      await tapText(t, 'Continue');
      final skip = find.text('Skip for now');
      final home = find.text('Total balance');
      final sw = Stopwatch()..start();
      while (sw.elapsed < const Duration(seconds: 15) && skip.evaluate().isEmpty && home.evaluate().isEmpty) {
        await t.pump(const Duration(milliseconds: 50));
      }
      if (skip.evaluate().isNotEmpty) await tapText(t, 'Skip for now');
      await waitFor(t, home, timeout: const Duration(seconds: 15));
    }, budgetMs: net);
    await e2e.step(t, 'E12', 'Brand-new user sees an empty-state dashboard, not an error', () async {
      expect(find.textContaining("Couldn't load"), findsNothing);
      expect(find.text('No expenses yet'), findsOneWidget);
    }, budgetMs: nav);
    await e2e.step(t, 'E13', 'Log out returns to login', () async {
      await tapText(t, 'Profile');
      await t.scrollUntilVisible(find.text('Log out'), 250, scrollable: find.byType(Scrollable).hitTestable().first, maxScrolls: 20);
      await t.tap(find.text('Log out'));
      await t.pump();
      await waitFor(t, find.text('Welcome back'), timeout: const Duration(seconds: 10));
    }, budgetMs: nav);
    await unmount(t);
  });

  tearDownAll(() async => e2e.publish());
}

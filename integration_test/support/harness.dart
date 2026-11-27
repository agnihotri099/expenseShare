import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart' show Scaffold, Text, TextFormField;

/// Android emulator's alias for the host machine, where the Firebase emulators run.
const emulatorHost = '10.0.2.2';
const e2eProject = 'demo-e2e';
const password = 'Passw0rdE2e';

/// Points the app at the LOCAL Firebase emulators. The Android build auto-creates the [DEFAULT] app from
/// google-services.json (production ids), so we reuse it and redirect Auth + Firestore to the emulators before
/// any other call. Safety net: the AVD is started with -dns-server 127.0.0.1, so nothing can resolve a Google host.
Future<String> bootEmulators() async {
  try {
    await Firebase.initializeApp();
  } catch (_) {/* already initialised natively */}
  await FirebaseAuth.instance.useAuthEmulator(emulatorHost, 9099);
  FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, 8080);
  FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: false);
  return Firebase.app().options.projectId;
}

/// Equivalent of clicking the link in the verification email (Auth emulator admin API).
Future<void> verifyEmailOnEmulator(String uid) async {
  final c = HttpClient();
  try {
    final r = await c.postUrl(Uri.parse('http://$emulatorHost:9099/identitytoolkit.googleapis.com/v1/accounts:update?key=fake'));
    r.headers
      ..contentType = ContentType.json
      ..set('Authorization', 'Bearer owner');
    r.write(jsonEncode({'localId': uid, 'emailVerified': true}));
    final res = await r.close();
    await res.drain<void>();
    if (res.statusCode != 200) throw StateError('verify failed ${res.statusCode}');
  } finally {
    c.close();
  }
}

/// One recorded UI step: what the user did, how long it took, and whether it behaved.
class StepResult {
  StepResult(this.id, this.title, this.ms, this.status, {this.error, this.screenshot, this.budgetMs});
  final String id, title, status;
  final int ms;
  final int? budgetMs;
  final String? error, screenshot;
  Map<String, Object?> toJson() => {'id': id, 'title': title, 'ms': ms, 'status': status, 'budgetMs': budgetMs, 'error': error, 'screenshot': screenshot};
}

class E2E {
  E2E(this.binding);
  final IntegrationTestWidgetsFlutterBinding binding;
  final steps = <StepResult>[];
  String projectId = '';
  String device = '';

  void publish() => binding.reportData = {
        'projectId': projectId, 'device': device, 'generatedAt': DateTime.now().toIso8601String(),
        'steps': steps.map((s) => s.toJson()).toList(), 'screenshotsB64': _shots,
      };

  final _shots = <String, String>{};
  bool _converted = false;
  void newTest() => _converted = false;
  Future<void> prepareScreenshots(WidgetTester t) async {
    if (_converted) return;
    await binding.convertFlutterSurfaceToImage();
    _converted = true;
    await t.pump();
  }

  Future<String?> shot(String name) async {
    try {
      final sw = Stopwatch()..start();
      // takeScreenshot waits for a rendered frame; an idle screen schedules none, so keep nudging the engine.
      final nudge = Timer.periodic(const Duration(milliseconds: 100), (_) => binding.scheduleFrame());
      final List<int> r;
      try {
        r = await binding.takeScreenshot(name).timeout(const Duration(seconds: 15));
      } finally {
        nudge.cancel();
      }
      _shots[name] = base64Encode(r);
      // ignore: avoid_print
      print('[E2E] screenshot $name ${r.length} bytes in ${sw.elapsedMilliseconds}ms');
      return '$name.png';
    } catch (e) {
      // ignore: avoid_print
      print('[E2E] screenshot failed: $e');
      return null;
    }
  }

  /// Records an extra measurement taken INSIDE a step (e.g. app-only latency without the test's own pumps).
  void metric(String id, String title, int ms, {required int budgetMs}) {
    final slow = ms > budgetMs;
    steps.add(StepResult(id, title, ms, slow ? 'slow' : 'pass',
        error: slow ? 'Took $ms ms, budget $budgetMs ms' : null, budgetMs: budgetMs));
    publish();
    // ignore: avoid_print
    print('[E2E] ${slow ? 'SLOW' : 'PASS'} $id ${ms}ms $title');
  }

  /// Runs [body] as one user-visible step. Never throws: failures and over-budget steps are recorded
  /// with a screenshot so the run continues and the report shows everything that went wrong.
  Future<bool> step(WidgetTester t, String id, String title, Future<void> Function() body, {int budgetMs = 4000}) async {
    final sw = Stopwatch()..start();
    String? error;
    try {
      await body();
      final ex = t.takeException();
      if (ex != null) error = 'Flutter exception: $ex';
    } catch (e) {
      error = e.toString().split('\n').take(3).join(' ');
      final texts = t.allWidgets.whereType<Text>().map((w) => w.data ?? '').where((x) => x.isNotEmpty).take(25).toList();
      error = '$error | visible: ${texts.join(' / ')}';
    }
    sw.stop();
    final slow = error == null && sw.elapsedMilliseconds > budgetMs;
    String? shotName;
    if (error != null || slow) shotName = await shot('${error != null ? 'FAIL' : 'SLOW'}_$id');
    steps.add(StepResult(id, title, sw.elapsedMilliseconds, error != null ? 'fail' : (slow ? 'slow' : 'pass'),
        error: error ?? (slow ? 'Took ${sw.elapsedMilliseconds} ms, budget $budgetMs ms' : null), screenshot: shotName, budgetMs: budgetMs));
    publish();
    // ignore: avoid_print
    print('[E2E] ${error != null ? 'FAIL' : slow ? 'SLOW' : 'PASS'} $id ${sw.elapsedMilliseconds}ms $title ${error ?? ''}');
    return error == null;
  }
}

/// Pumps real time until [f] is on screen; returns elapsed ms.
Future<int> waitFor(WidgetTester t, Finder f, {Duration timeout = const Duration(seconds: 20)}) async {
  final sw = Stopwatch()..start();
  while (sw.elapsed < timeout) {
    await t.pump(const Duration(milliseconds: 50));
    if (f.evaluate().isNotEmpty) return sw.elapsedMilliseconds;
  }
  throw TimeoutException('Timed out after ${timeout.inSeconds}s waiting for ${f.description}');
}

Future<void> waitGone(WidgetTester t, Finder f, {Duration timeout = const Duration(seconds: 20)}) async {
  final sw = Stopwatch()..start();
  while (sw.elapsed < timeout) {
    await t.pump(const Duration(milliseconds: 50));
    if (f.evaluate().isEmpty) return;
  }
  throw TimeoutException('Timed out waiting for ${f.description} to disappear');
}

Future<void> settleFor(WidgetTester t, [int ms = 400]) async {
  final sw = Stopwatch()..start();
  while (sw.elapsedMilliseconds < ms) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> tapText(WidgetTester t, String text, {int index = 0}) async {
  final f = find.text(text);
  await waitFor(t, f);
  // Prefer a visible match (routes/tabs underneath stay mounted); otherwise scroll the top-most one into view.
  final visible = f.hitTestable();
  final target = visible.evaluate().length > index ? visible.at(index) : f.last;
  await t.ensureVisible(target);
  await t.pump();
  await t.tap(target);
  await t.pump();
}

Future<void> enterField(WidgetTester t, int index, String text, {bool last = false}) async {
  // `last`: the screen's only field - take the top-most one in the tree (routes underneath stay mounted)
  final all = find.byType(TextFormField);
  final f = last ? all.last : all.at(index);
  await t.ensureVisible(f);
  final controller = t.widget<TextFormField>(f).controller;
  if (last && controller != null) {
    // Set the text directly: tapping the field would raise the soft keyboard, and the headless emulator's IME
    // animation can stall frame production for the rest of the test.
    controller.text = text;
  } else {
    await t.enterText(f, text);
    if (controller != null && controller.text != text) controller.text = text;
  }
  await t.pump();
}

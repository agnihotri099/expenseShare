import 'dart:convert';
import 'dart:io';
import 'package:integration_test/integration_test_driver_extended.dart';

/// Host-side driver: persists on-device screenshots and the timing/step report.
/// Env: E2E_LABEL (idle|load), E2E_OUT (default e2e/results).
Future<void> main() {
  final out = Platform.environment['E2E_OUT'] ?? 'e2e/results';
  final label = Platform.environment['E2E_LABEL'] ?? 'run';
  return integrationDriver(
    onScreenshot: (name, bytes, [args]) async {
      final f = File('$out/screenshots/$label/$name.png')..createSync(recursive: true);
      f.writeAsBytesSync(bytes);
      return true;
    },
    responseDataCallback: (data) async {
      final shots = (data?['screenshotsB64'] as Map?) ?? const {};
      for (final e in shots.entries) {
        File('$out/screenshots/$label/${e.key}.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(base64Decode(e.value as String));
      }
      data = {...?data}..remove('screenshotsB64');
      File('$out/ui-results-$label.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(const JsonEncoder.withIndent('  ').convert(data));
    },
  );
}

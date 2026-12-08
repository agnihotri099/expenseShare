import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_providers.dart';

/// Reads and writes the user's appearance choice on `users/{uid}.themeMode`
/// ("light" | "dark" | "system"), same pattern as the currency preference.
class ThemeRepository {
  ThemeRepository({FirebaseFirestore? firestore}) : _firestore = firestore;
  final FirebaseFirestore? _firestore;
  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  Stream<String?> watch(String uid) =>
      _db.collection('users').doc(uid).snapshots().map((s) => s.data()?['themeMode'] as String?);

  Future<void> save(String uid, String mode) => _db
      .collection('users')
      .doc(uid)
      .set({'themeMode': mode, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
}

final themeRepositoryProvider = Provider<ThemeRepository>((ref) => ThemeRepository());

ThemeMode themeModeFromName(String? name) => switch (name) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

/// Single source of truth for Light / Dark / System. Applies immediately,
/// persists to the profile, and is restored on the next launch / device.
class ThemeModeController extends Notifier<ThemeMode> {
  StreamSubscription<String?>? _sub;
  int _saving = 0; // in-flight saves: ignore stale snapshots meanwhile

  @override
  ThemeMode build() {
    final uid = ref.watch(currentUserProvider.select((u) => u?.uid));
    ref.onDispose(() => _sub?.cancel());
    _sub?.cancel();
    if (uid != null) {
      try {
        _sub = ref.read(themeRepositoryProvider).watch(uid).listen(
          (name) {
            if (name == null) return;
            scheduleMicrotask(() {
              if (!ref.mounted || _saving > 0) return;
              final next = themeModeFromName(name);
              if (next != state) state = next;
            });
          },
          onError: (Object e) => debugPrint('theme stream failed: $e'),
        );
      } catch (e) {
        debugPrint('theme stream unavailable: $e');
      }
    }
    return ThemeMode.system;
  }

  /// Applies the change immediately, then persists it. Keeps the new value
  /// locally even if saving fails (appearance is not worth reverting).
  Future<bool> setMode(ThemeMode mode) async {
    state = mode;
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return true;
    _saving++;
    try {
      await ref.read(themeRepositoryProvider).save(uid, mode.name);
      return true;
    } catch (e) {
      debugPrint('saving theme failed: $e');
      return false;
    } finally {
      _saving--;
    }
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

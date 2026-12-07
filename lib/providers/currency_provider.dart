import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import 'auth_providers.dart';

/// One supported currency (see [currencies] for the picker list).
@immutable
class Currency {
  const Currency(this.code, this.name, this.symbol);
  final String code;
  final String name;
  final String symbol;

  static const usd = Currency('USD', 'US Dollar', r'$');

  static Currency fromCode(String? code) {
    for (final c in currencies) {
      if (c[0] == code) return Currency(c[0], c[1], c[2]);
    }
    return usd;
  }

  /// Formats [v] (sign dropped — callers show direction separately) with
  /// thousands separators, e.g. `₹1,234.50`.
  String format(double v) {
    final fixed = v.abs().toStringAsFixed(code == 'JPY' ? 0 : 2);
    final grouped = fixed.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(\.|$))'), (m) => '${m[1]},');
    return '$symbol$grouped';
  }

  @override
  bool operator ==(Object other) => other is Currency && other.code == code;
  @override
  int get hashCode => code.hashCode;
}

/// Reads and writes the user's chosen currency on `users/{uid}.defaultCurrency`.
class CurrencyRepository {
  CurrencyRepository({FirebaseFirestore? firestore}) : _firestore = firestore;
  final FirebaseFirestore? _firestore;
  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  Stream<String?> watch(String uid) =>
      _db.collection('users').doc(uid).snapshots().map((s) => s.data()?['defaultCurrency'] as String?);

  Future<void> save(String uid, String code) => _db
      .collection('users')
      .doc(uid)
      .set({'defaultCurrency': code, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
}

final currencyRepositoryProvider = Provider<CurrencyRepository>((ref) => CurrencyRepository());

/// Single source of truth for the app currency. Every screen that shows or
/// enters an amount watches this, so a change in Profile → Currency shows up
/// everywhere immediately and survives restarts / other devices.
class CurrencyController extends Notifier<Currency> {
  StreamSubscription<String?>? _sub;

  @override
  Currency build() {
    final uid = ref.watch(currentUserProvider.select((u) => u?.uid));
    ref.onDispose(() => _sub?.cancel());
    _sub?.cancel();
    if (uid != null) {
      try {
        _sub = ref.read(currencyRepositoryProvider).watch(uid).listen(
          (code) {
            if (code == null) return;
            // Apply after build() returns: a stream may emit synchronously on
            // listen, and build's own return value would overwrite it.
            scheduleMicrotask(() {
              if (ref.mounted) state = Currency.fromCode(code);
            });
          },
          onError: (Object e) => debugPrint('currency stream failed: $e'),
        );
      } catch (e) {
        debugPrint('currency stream unavailable: $e');
      }
    }
    return Currency.usd;
  }

  /// Applies the change immediately, then persists it. Reverts if saving fails.
  Future<bool> setCurrency(String code) async {
    final previous = state;
    state = Currency.fromCode(code);
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return true;
    try {
      await ref.read(currencyRepositoryProvider).save(uid, code);
      return true;
    } catch (e) {
      debugPrint('saving currency failed: $e');
      state = previous;
      return false;
    }
  }
}

final currencyProvider = NotifierProvider<CurrencyController, Currency>(CurrencyController.new);

extension CurrencyRef on WidgetRef {
  /// Formats [v] in a specific currency [code] (e.g. a group's); falls back to
  /// the primary currency when [code] is null. Rebuilds on primary changes too.
  String moneyIn(String? code, double v) {
    final primary = watch(currencyProvider);
    return (code == null ? primary : Currency.fromCode(code)).format(v);
  }

  /// Formats an amount in the current currency and rebuilds when it changes.
  /// Use only while building; in callbacks use `read(currencyProvider).format`.
  String money(double v) => watch(currencyProvider).format(v);
}

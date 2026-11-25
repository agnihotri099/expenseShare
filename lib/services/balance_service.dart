import '../models/firestore_models.dart';

/// Pure, client-side balance math. All amounts use plain `double` dollars
/// (not integer minor units) — a deliberate MVP simplification; see
/// plan notes for the trade-offs vs. the original ledger design.
class BalanceService {
  const BalanceService();

  /// Net balance of [myUid] against every other person they share an
  /// expense or settlement with. Positive = they owe [myUid]; negative =
  /// [myUid] owes them.
  ///
  /// Handles single- or multi-payer expenses: each participant's share is
  /// attributed to each payer in proportion to how much that payer covered
  /// of the total.
  Map<String, double> pairwiseBalances(
    String myUid,
    Iterable<ExpenseDoc> expenses,
    Iterable<SettlementDoc> settlements,
  ) {
    final result = <String, double>{};
    void add(String uid, double delta) => result[uid] = (result[uid] ?? 0) + delta;

    for (final e in expenses) {
      final totalPaid = e.payers.fold<double>(0, (a, p) => a + p.amount);
      if (totalPaid <= 0) continue;
      for (final payer in e.payers) {
        final payerFraction = payer.amount / totalPaid;
        for (final participant in e.participants) {
          if (participant.uid == payer.uid) continue;
          final delta = participant.share * payerFraction;
          if (participant.uid == myUid) {
            add(payer.uid, -delta);
          } else if (payer.uid == myUid) {
            add(participant.uid, delta);
          }
        }
      }
    }

    for (final s in settlements) {
      if (s.fromUid == myUid) {
        add(s.toUid, s.amount);
      } else if (s.toUid == myUid) {
        add(s.fromUid, -s.amount);
      }
    }

    return result;
  }

  /// [myUid]'s single aggregate net position across the given expenses and
  /// settlements (sum of amounts paid minus shares owed, adjusted for
  /// settlements). Positive = overall owed to [myUid].
  double netBalance(
    String myUid,
    Iterable<ExpenseDoc> expenses,
    Iterable<SettlementDoc> settlements,
  ) {
    var net = 0.0;
    for (final e in expenses) {
      net += e.paidBy(myUid) - e.shareOf(myUid);
    }
    for (final s in settlements) {
      if (s.fromUid == myUid) net += s.amount;
      if (s.toUid == myUid) net -= s.amount;
    }
    return net;
  }
}

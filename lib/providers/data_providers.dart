import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/format.dart';
import '../models/firestore_models.dart';
import '../models/models.dart';
import '../providers/auth_providers.dart';
import '../providers/currency_provider.dart';
import '../services/balance_service.dart';
import '../services/expense_repository.dart';
import '../services/friend_repository.dart';
import '../services/group_repository.dart';
import '../services/notification_repository.dart';
import '../services/settlement_repository.dart';

// --- Repositories ---------------------------------------------------------

final friendRepositoryProvider = Provider<FriendRepository>((ref) => FriendRepository());
final groupRepositoryProvider = Provider<GroupRepository>((ref) => GroupRepository());
final notificationRepositoryProvider = Provider<NotificationRepository>((ref) => NotificationRepository());
final expenseRepositoryProvider =
    Provider<ExpenseRepository>((ref) => ExpenseRepository(notifications: ref.watch(notificationRepositoryProvider)));
final settlementRepositoryProvider =
    Provider<SettlementRepository>((ref) => SettlementRepository(notifications: ref.watch(notificationRepositoryProvider)));
const balanceService = BalanceService();

// --- Raw Firestore streams for the signed-in user -------------------------

final rawFriendshipsProvider = StreamProvider<List<FriendshipDoc>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) return const Stream.empty();
  return ref.watch(friendRepositoryProvider).watchFriends(uid);
});

final rawGroupsProvider = StreamProvider<List<GroupDoc>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) return const Stream.empty();
  return ref.watch(groupRepositoryProvider).watchGroups(uid);
});

final rawExpensesProvider = StreamProvider<List<ExpenseDoc>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) return const Stream.empty();
  return ref.watch(expenseRepositoryProvider).watchMyExpenses(uid);
});

final rawSettlementsProvider = StreamProvider<List<SettlementDoc>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) return const Stream.empty();
  return ref.watch(settlementRepositoryProvider).watchMySettlements(uid);
});

final rawNotificationsProvider = StreamProvider<List<NotificationDoc>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) return const Stream.empty();
  return ref.watch(notificationRepositoryProvider).watchMyNotifications(uid);
});

/// Incoming friend requests directed at the signed-in user (status='requested').
final incomingFriendRequestsProvider = StreamProvider<List<FriendshipDoc>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) return const Stream.empty();
  return ref.watch(friendRepositoryProvider).watchIncomingRequests(uid);
});

/// Group-scoped expenses/settlements, independent of whether the signed-in
/// user is personally a participant — used to show every expense in a
/// group, not just "my" ones.
final groupExpensesProvider =
    StreamProvider.family<List<ExpenseDoc>, String>((ref, groupId) => ref.watch(expenseRepositoryProvider).watchGroupExpenses(groupId));
final groupSettlementsProvider = StreamProvider.family<List<SettlementDoc>, String>(
    (ref, groupId) => ref.watch(settlementRepositoryProvider).watchGroupSettlements(groupId));

// --- Combined, UI-shaped data ---------------------------------------------

AsyncValue<T>? _firstError<T>(List<AsyncValue> values) {
  for (final v in values) {
    if (v.hasError) return AsyncValue.error(v.error!, v.stackTrace!);
  }
  return null;
}

/// Group id -> currency code, for groups that picked one at creation.
final groupCurrencyMapProvider = Provider<Map<String, String>>((ref) {
  final groups = ref.watch(rawGroupsProvider).value ?? const <GroupDoc>[];
  return {for (final g in groups) if (g.currency != null) g.id: g.currency!};
});

/// The currency amounts of [groupId] are shown in: the group's own, else the
/// user's primary (also for friend-only expenses and legacy groups).
final currencyForGroupProvider = Provider.family<Currency, String?>((ref, groupId) {
  final primary = ref.watch(currencyProvider);
  if (groupId == null) return primary;
  final code = ref.watch(groupCurrencyMapProvider)[groupId];
  return code == null ? primary : Currency.fromCode(code);
});

/// True when an item in [groupId] is denominated in the user's primary
/// currency. Global totals only add these up: there are no exchange rates, so
/// adding amounts of different currencies together would be meaningless.
bool _inPrimary(String? groupId, Map<String, String> groupCurrencies, String primaryCode) =>
    groupId == null || (groupCurrencies[groupId] ?? primaryCode) == primaryCode;

/// Friends with their real, live-computed balance (positive = they owe you).
/// Only active (accepted) friendships are shown — pending invites and
/// unaccepted requests are excluded.
final friendsProvider = Provider<AsyncValue<List<Person>>>((ref) {
  final friendships = ref.watch(rawFriendshipsProvider);
  final expenses = ref.watch(rawExpensesProvider);
  final settlements = ref.watch(rawSettlementsProvider);
  final err = _firstError<List<Person>>([friendships, expenses, settlements]);
  if (err != null) return err;
  if (!friendships.hasValue || !expenses.hasValue || !settlements.hasValue) return const AsyncValue.loading();

  final myUid = ref.watch(currentUserProvider)?.uid;
  if (myUid == null) return const AsyncValue.data([]);
  final primaryCode = ref.watch(currencyProvider).code;
  final gc = ref.watch(groupCurrencyMapProvider);
  final pairwise = balanceService.pairwiseBalances(
    myUid,
    expenses.value!.where((e) => _inPrimary(e.groupId, gc, primaryCode)),
    settlements.value!.where((s) => _inPrimary(s.groupId, gc, primaryCode)),
  );
  // Each accepted friendship has one active document owned by each user.
  // The other user's mirror is also visible through memberUids, so only use
  // this user's document to avoid rendering the same friend twice.
  final byFriendUid = <String, FriendshipDoc>{};
  for (final friendship in friendships.value!) {
    final friendUid = friendship.friendUid;
    if (!friendship.isActive ||
        friendship.ownerUid != myUid ||
        friendUid == null) {
      continue;
    }
    byFriendUid.putIfAbsent(friendUid, () => friendship);
  }
  final list = byFriendUid.entries
      .map((entry) => Person(
            entry.key,
            entry.value.friendName,
            entry.value.friendEmail,
            pairwise[entry.key] ?? 0,
          ))
      .toList()
    ..sort((a, b) => a.name.compareTo(b.name));
  return AsyncValue.data(list);
});

/// Only friends who already have an ExpenseShare account — the set you can
/// add to a group (pending/invited contacts and unaccepted requests can't be
/// group members yet).
final linkedFriendsProvider = Provider<AsyncValue<List<Person>>>((ref) {
  final friendships = ref.watch(rawFriendshipsProvider);
  return friendships.whenData((list) {
    final friends = ref.watch(friendsProvider).value ?? const <Person>[];
    // Only include docs that are fully active (not 'pending' or 'requested').
    final linkedIds = list.where((f) => f.isActive).map((f) => f.otherId).toSet();
    return friends.where((p) => linkedIds.contains(p.id)).toList();
  });
});

/// Groups with a live-computed "my balance in this group" figure.
final groupsProvider = Provider<AsyncValue<List<Group>>>((ref) {
  final groups = ref.watch(rawGroupsProvider);
  final expenses = ref.watch(rawExpensesProvider);
  final settlements = ref.watch(rawSettlementsProvider);
  final err = _firstError<List<Group>>([groups, expenses, settlements]);
  if (err != null) return err;
  if (!groups.hasValue || !expenses.hasValue || !settlements.hasValue) return const AsyncValue.loading();

  final myUid = ref.watch(currentUserProvider)?.uid;
  if (myUid == null) return const AsyncValue.data([]);
  final list = groups.value!.map((g) {
    final myExpensesInGroup = expenses.value!.where((e) => e.groupId == g.id);
    final mySettlementsInGroup = settlements.value!.where((s) => s.groupId == g.id);
    final balance = balanceService.netBalance(myUid, myExpensesInGroup, mySettlementsInGroup);
    final members = g.memberInfo.entries
        .where((e) => e.key != myUid)
        .map((e) => Person(e.key, e.value.name, e.value.email, 0))
        .toList();
    return Group(g.id, g.name, g.type, members, balance, currency: g.currency);
  }).toList()
    ..sort((a, b) => a.name.compareTo(b.name));
  return AsyncValue.data(list);
});

/// All of the signed-in user's expenses, newest first, in the UI shape the
/// existing screens already render (Home recent activity, Transaction
/// history).
final myExpensesUiProvider = Provider<AsyncValue<List<Expense>>>((ref) {
  final expenses = ref.watch(rawExpensesProvider);
  final myUid = ref.watch(currentUserProvider)?.uid;
  return expenses.whenData((list) {
    if (myUid == null) return const <Expense>[];
    final gc = ref.watch(groupCurrencyMapProvider);
    return list.map((e) => _toUiExpense(e, myUid, gc[e.groupId])).toList();
  });
});

Expense _toUiExpense(ExpenseDoc e, String myUid, [String? currency]) {
  final payerName = e.payers.length == 1
      ? (e.payers.first.uid == myUid ? 'You' : e.payers.first.name)
      : e.payers.map((p) => p.uid == myUid ? 'You' : p.name).join(' & ');
  return Expense(
    e.id,
    e.description,
    e.category,
    e.amount,
    payerName,
    formatExpenseDate(e.createdAt),
    e.groupId == null ? 'Friends' : e.groupName,
    e.shareOf(myUid),
    yourPaid: e.paidBy(myUid),
    currency: currency,
  );
}

/// Every expense in a specific group (regardless of whether the signed-in
/// user is personally a participant), for the Group Details screen.
final groupExpensesUiProvider = Provider.family<AsyncValue<List<Expense>>, String>((ref, groupId) {
  final expenses = ref.watch(groupExpensesProvider(groupId));
  final myUid = ref.watch(currentUserProvider)?.uid;
  return expenses.whenData((list) {
    if (myUid == null) return const <Expense>[];
    final code = ref.watch(groupCurrencyMapProvider)[groupId];
    return list.map((e) => _toUiExpense(e, myUid, code)).toList();
  });
});

/// Per-member balance within one group (for the Group Members screen).
final groupMemberBalancesProvider = Provider.family<AsyncValue<Map<String, double>>, String>((ref, groupId) {
  final expenses = ref.watch(groupExpensesProvider(groupId));
  final settlements = ref.watch(groupSettlementsProvider(groupId));
  final err = _firstError<Map<String, double>>([expenses, settlements]);
  if (err != null) return err;
  if (!expenses.hasValue || !settlements.hasValue) return const AsyncValue.loading();
  final myUid = ref.watch(currentUserProvider)?.uid;
  if (myUid == null) return const AsyncValue.data({});
  return AsyncValue.data(balanceService.pairwiseBalances(myUid, expenses.value!, settlements.value!));
});

/// Notifications in the UI shape existing screens render.
final notificationsUiProvider = Provider<AsyncValue<List<AppNotification>>>((ref) {
  final raw = ref.watch(rawNotificationsProvider);
  return raw.whenData((list) {
    final visibleFriendRequests = <String>{};
    return list.where((notification) {
        if (notification.type != 'friend_request') return true;
        // Collapse legacy duplicate request notifications (which had no
        // requestId) and retries for the same request into one visible item.
        final key = notification.requestId != null
            ? 'request:${notification.requestId}'
            : 'actor:${notification.actorUid ?? notification.id}';
        return visibleFriendRequests.add(key);
      }).map((n) => AppNotification(
            n.id,
            n.title,
            n.body,
            formatRelativeTime(n.createdAt),
            n.type,
            !n.read,
            requestId: n.requestId,
            actorUid: n.actorUid,
            actorName: n.actorName,
            actorEmail: n.actorEmail,
          )).toList();
  });
});

/// Number of unread notifications; drives the bell badge.
final unreadNotificationCountProvider = Provider<int>((ref) {
  final list = ref.watch(notificationsUiProvider).value ?? const <AppNotification>[];
  return list.where((n) => n.unread).length;
});

/// Dashboard-level totals derived from the friends list.
({double total, double owe, double owed}) dashboardTotals(List<Person> friends) {
  final owe = friends.where((f) => f.balance < 0).fold<double>(0, (a, f) => a + f.balance.abs());
  final owed = friends.where((f) => f.balance > 0).fold<double>(0, (a, f) => a + f.balance);
  return (total: owed - owe, owe: owe, owed: owed);
}

// --- Reports ---------------------------------------------------------------

enum ReportPeriod { thisMonth, lastMonth, year }

class ReportData {
  final double totalSpent;
  final double yourShare;
  final List<(String category, double fraction)> byCategory;
  final List<double> weekly; // last 7 days, normalized 0..1 for bar heights
  const ReportData({required this.totalSpent, required this.yourShare, required this.byCategory, required this.weekly});
}

bool _inPeriod(DateTime d, ReportPeriod period) {
  final now = DateTime.now();
  switch (period) {
    case ReportPeriod.thisMonth:
      return d.year == now.year && d.month == now.month;
    case ReportPeriod.lastMonth:
      final prev = DateTime(now.year, now.month - 1);
      return d.year == prev.year && d.month == prev.month;
    case ReportPeriod.year:
      return d.year == now.year;
  }
}

final reportsProvider = Provider.family<AsyncValue<ReportData>, ReportPeriod>((ref, period) {
  final expenses = ref.watch(rawExpensesProvider);
  final myUid = ref.watch(currentUserProvider)?.uid;
  return expenses.whenData((all) {
    if (myUid == null) return const ReportData(totalSpent: 0, yourShare: 0, byCategory: [], weekly: [0, 0, 0, 0, 0, 0, 0]);
    final gc = ref.watch(groupCurrencyMapProvider);
    final primaryCode = ref.watch(currencyProvider).code;
    // Reports total money, so only the primary currency is included.
    all = all.where((e) => _inPrimary(e.groupId, gc, primaryCode)).toList();
    final inPeriod = all.where((e) => _inPeriod(e.createdAt, period)).toList();
    final totalSpent = inPeriod.fold<double>(0, (a, e) => a + e.amount);
    final yourShare = inPeriod.fold<double>(0, (a, e) => a + e.shareOf(myUid));

    final byCategoryShare = <String, double>{};
    for (final e in inPeriod) {
      byCategoryShare[e.category] = (byCategoryShare[e.category] ?? 0) + e.shareOf(myUid);
    }
    final byCategory = byCategoryShare.entries.where((e) => e.value > 0).map((e) => (e.key, e.value / (yourShare == 0 ? 1 : yourShare))).toList()
      ..sort((a, b) => b.$2.compareTo(a.$2));

    final now = DateTime.now();
    final weekly = List<double>.filled(7, 0);
    for (final e in all) {
      final diff = DateTime(now.year, now.month, now.day).difference(DateTime(e.createdAt.year, e.createdAt.month, e.createdAt.day)).inDays;
      if (diff >= 0 && diff < 7) weekly[6 - diff] += e.shareOf(myUid);
    }
    final maxWeekly = weekly.fold<double>(0, (a, b) => b > a ? b : a);
    final normalizedWeekly = maxWeekly > 0 ? weekly.map((v) => v / maxWeekly).toList() : weekly;

    return ReportData(totalSpent: totalSpent, yourShare: yourShare, byCategory: byCategory, weekly: normalizedWeekly);
  });
});

/// Live single-expense stream used by the details/edit screens.
final expenseDocProvider = StreamProvider.family<ExpenseDoc?, String>((ref, id) => ref.watch(expenseRepositoryProvider).watchExpense(id));

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/routes.dart';
import '../core/theme.dart';
import '../providers/auth_providers.dart';
import '../providers/data_providers.dart';
import '../widgets/app_widgets.dart';
import 'expense_screens.dart' show AddExpenseArgs;
import 'account_screens.dart';
import 'friends_screens.dart';
import 'groups_screens.dart';
import '../providers/currency_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  static const _tabs = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.groups_outlined, Icons.groups_rounded, 'Groups'),
    (Icons.people_outline, Icons.people_rounded, 'Friends'),
    (Icons.person_outline, Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [DashboardTab(), GroupsTab(), FriendsTab(), ProfileTab()],
      ),
      // Flat, full-width dock: docked "Add expense" bar over a labelled tab strip.
      bottomNavigationBar: Material(
        color: AppColors.surface,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_index == 0 && MediaQuery.of(context).viewInsets.bottom == 0)
                Material(
                  color: AppColors.accentFill,
                  child: InkWell(
                    onTap: () => Navigator.pushNamed(context, Routes.addExpense, arguments: const AddExpenseArgs()),
                    child: const SizedBox(
                      height: 52,
                      width: double.infinity,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_rounded, color: Colors.white),
                          SizedBox(width: 8),
                          Text('Add expense', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                        ],
                      ),
                    ),
                  ),
                ),
              Container(
                decoration: BoxDecoration(border: Border(top: BorderSide(color: AppColors.border))),
                child: Row(
                  children: [
                    for (var i = 0; i < _tabs.length; i++) Expanded(child: _dockCell(i)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dockCell(int i) {
    final t = _tabs[i];
    final on = i == _index;
    return Semantics(
      button: true,
      selected: on,
      label: t.$3,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => setState(() => _index = i),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 4px royal bar (6.8:1 on white). Cyan is reserved for night surfaces.
            Container(height: 4, color: on ? AppColors.accent : Colors.transparent),
            const SizedBox(height: 8),
            Icon(on ? t.$2 : t.$1, size: 24, color: on ? AppColors.accent : AppColors.slate),
            const SizedBox(height: 2),
            Text(t.$3,
                maxLines: 1,
                style: TextStyle(fontSize: 13, fontWeight: on ? FontWeight.w800 : FontWeight.w600, color: on ? AppColors.accent : AppColors.slate)),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}

class DashboardTab extends ConsumerStatefulWidget {
  const DashboardTab({super.key});

  @override
  ConsumerState<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends ConsumerState<DashboardTab> {
  static const _days = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
  static const _months = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];

  Widget _pad(Widget c, [double v = 0]) => Padding(padding: EdgeInsets.symmetric(horizontal: 20, vertical: v), child: c);

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final name = (user?.displayName.trim().isNotEmpty ?? false) ? user!.displayName.trim() : 'there';
    final firstName = name.split(' ').first;
    final friendsAsync = ref.watch(friendsProvider);
    final expensesAsync = ref.watch(myExpensesUiProvider);
    final groups = ref.watch(groupsProvider).value ?? const [];
    final unreadCount = ref.watch(unreadNotificationCountProvider);

    if (friendsAsync.isLoading || expensesAsync.isLoading) {
      return const SafeArea(child: SkeletonList(count: 7));
    }
    final error = friendsAsync.error ?? expensesAsync.error;
    if (error != null) {
      return SafeArea(
        child: StateMessage(
          icon: Icons.error_outline_rounded,
          title: "Couldn't load your dashboard",
          message: 'Check your connection and try again.',
          actionLabel: 'Retry',
          onAction: () {
            ref.invalidate(friendsProvider);
            ref.invalidate(myExpensesUiProvider);
          },
        ),
      );
    }
    final friends = friendsAsync.value ?? const [];
    final expenses = expensesAsync.value ?? const [];
    final totals = dashboardTotals(friends);
    final open = friends.where((f) => f.balance != 0).length;
    final now = DateTime.now();
    final sum = totals.owe + totals.owed;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(friendsProvider);
          ref.invalidate(myExpensesUiProvider);
        },
        child: ListView(
          padding: const EdgeInsets.only(top: 12, bottom: 24),
          children: [
            // Masthead: date overline + greeting, avatar + bell at right.
            _pad(Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${_days[now.weekday - 1]} ${now.day} ${_months[now.month - 1]}', style: AppText.caption),
                      const SizedBox(height: 2),
                      const SizedBox(height: 4),
                      Text(_greeting().toUpperCase(), style: AppText.overline.copyWith(color: AppColors.slate, fontSize: 12)),
                      Text(firstName, style: AppText.h1),
                    ],
                  ),
                ),
                IconButton(
                  style: IconButton.styleFrom(
                    side: BorderSide(color: AppColors.border),
                    fixedSize: const Size(48, 48),
                  ),
                  onPressed: () => Navigator.pushNamed(context, Routes.notifications),
                  icon: Badge(
                    smallSize: 8,
                    backgroundColor: AppColors.accent,
                    isLabelVisible: unreadCount > 0,
                    child: Icon(Icons.notifications_none_rounded, color: AppColors.ink),
                  ),
                ),
              ],
            )),
            const SizedBox(height: 28),
            // Net balance as typography on the page itself: no hero card.
            _pad(Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total balance', style: AppText.overline.copyWith(color: AppColors.slate)),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('${totals.total >= 0 ? '+' : ''}${ref.money(totals.total)}', style: AppText.display),
                ),
                const SizedBox(height: 2),
                Text(sum == 0 ? 'All settled up' : (totals.total >= 0 ? 'You are owed overall' : 'You owe overall'), style: AppText.muted),
                const SizedBox(height: 18),
                // Segmented rule: owed (royal) vs owe (light blue); values are labelled below.
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 10,
                    child: sum == 0
                        ? ColoredBox(color: AppColors.border, child: SizedBox.expand())
                        : Row(children: [
                            Expanded(flex: (totals.owed * 1000).round().clamp(1, 1 << 30), child: ColoredBox(color: AppColors.accent, child: SizedBox.expand())),
                            const SizedBox(width: 2),
                            Expanded(flex: (totals.owe * 1000).round().clamp(1, 1 << 30), child: ColoredBox(color: AppColors.dark ? AppColors.outline : AppColors.light, child: const SizedBox.expand())),
                          ]),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _stat('You are owed', ref.money(totals.owed), AppColors.accent)),
                    Container(width: 1, height: 40, color: AppColors.border),
                    const SizedBox(width: 16),
                    Expanded(child: _stat('You owe', ref.money(totals.owe), AppColors.ink)),
                  ],
                ),
                if (groups.any((g) => g.currency != null && g.currency != ref.watch(currencyProvider).code)) ...[
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded, size: 16, color: AppColors.slate),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Totals count ${ref.watch(currencyProvider).code} only. Groups in other currencies show their own balance.',
                          style: AppText.caption,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            )),
            const SizedBox(height: 24),
            // The single inverted band on a light screen.
            Container(
              decoration: BoxDecoration(border: AppColors.dark ? const Border(top: BorderSide(color: AppColors.cyan, width: 3)) : null),
              child: Material(
              color: AppColors.band,
              child: InkWell(
                onTap: () => Navigator.pushNamed(context, Routes.settleUp),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Row(
                    children: [
                      const Icon(Icons.handshake_rounded, color: AppColors.cyan),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Settle up', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
                            Text(open == 0 ? 'Nothing outstanding' : '$open open balance${open == 1 ? '' : 's'}',
                                style: TextStyle(color: AppColors.bandSub, fontSize: 14, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_rounded, color: Colors.white),
                    ],
                  ),
                ),
              ),
            )),
            _pad(Row(
              children: [
                Expanded(child: _link(Icons.account_balance_wallet_outlined, 'Balances', Routes.balances)),
                Container(width: 1, height: 28, color: AppColors.border),
                Expanded(child: _link(Icons.insights_outlined, 'Reports', Routes.reports)),
              ],
            ), 4),
            if (groups.isNotEmpty) ...[
              const SizedBox(height: 20),
              _pad(const SectionHeader('Groups')),
              // One shared panel, ruled rows: no card-per-row.
              _pad(Column(
                  children: [
                    for (final g in groups.take(3))
                      ListRow(
                        leading: IconTile(Icons.groups_rounded, size: 40),
                        title: g.name,
                        subtitle: '${g.members.length} member${g.members.length == 1 ? '' : 's'}',
                        trailing: BalanceText(g.balance, currency: g.currency),
                        onTap: () => Navigator.pushNamed(context, Routes.groupDetails, arguments: g),
                      ),
                  ],
              )),
            ],
            const SizedBox(height: 24),
            _pad(SectionHeader('Recent activity', action: 'See all', onAction: () => Navigator.pushNamed(context, Routes.history))),
            if (expenses.isEmpty)
              _pad(Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(child: Text('0', style: AppText.display.copyWith(color: AppColors.light, fontSize: 72))),
                    Text('No expenses yet', style: AppText.title),
                    const SizedBox(height: 4),
                    Text('Add your first expense to get started.', style: AppText.muted),
                  ],
                ),
              ))
            else
              // Timeline spine: 2px rule with a dot per entry.
              _pad(Column(
                children: [
                  for (final e in expenses.take(5))
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            width: 22,
                            child: Stack(
                              alignment: Alignment.topCenter,
                              children: [
                                Positioned.fill(child: Center(child: Container(width: 2, color: AppColors.border))),
                                Positioned(
                                  top: 26,
                                  child: Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: AppColors.bg,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: AppColors.accent, width: 3),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: ListRow(
                              leading: IconTile(categoryIcon(e.category)),
                              title: e.title,
                              subtitle: '${e.group} · ${e.date}',
                              trailing: BalanceText(e.yourNet, currency: e.currency),
                              onTap: () => Navigator.pushNamed(context, Routes.expenseDetails, arguments: e.id),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              )),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value, Color c) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.caption),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 20, fontFeatures: const [FontFeature.tabularFigures()])),
            ),
          ],
        ),
      );

  Widget _link(IconData icon, String label, String route) => InkWell(
        onTap: () => Navigator.pushNamed(context, route),
        child: SizedBox(
          height: 52,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 20, color: AppColors.accent),
                  const SizedBox(width: 8),
                  Text(label, style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700, fontSize: 15)),
                ],
              ),
            ),
          ),
        ),
      );
}

String _greeting() {
  final h = DateTime.now().hour;
  return h < 12 ? 'Good morning' : (h < 18 ? 'Good afternoon' : 'Good evening');
}

IconData categoryIcon(String c) => switch (c) {
  'Food' => Icons.restaurant_rounded,
  'Transport' => Icons.directions_car_rounded,
  'Utilities' => Icons.bolt_rounded,
  'Entertainment' => Icons.movie_rounded,
  'Shopping' => Icons.shopping_bag_rounded,
  _ => Icons.receipt_long_rounded,
};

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [DashboardTab(), GroupsTab(), FriendsTab(), ProfileTab()],
      ),
      floatingActionButton: _index == 3
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.pushNamed(context, Routes.addExpense, arguments: const AddExpenseArgs()),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add expense', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        backgroundColor: Colors.white,
        indicatorColor: AppColors.primary.withValues(alpha: 0.12),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups_rounded), label: 'Groups'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people_rounded), label: 'Friends'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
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
  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final name = (user?.displayName.trim().isNotEmpty ?? false) ? user!.displayName.trim() : 'there';
    final firstName = name.split(' ').first;
    final friendsAsync = ref.watch(friendsProvider);
    final expensesAsync = ref.watch(myExpensesUiProvider);
    final unreadCount = ref.watch(unreadNotificationCountProvider);

    if (friendsAsync.isLoading || expensesAsync.isLoading) {
      return const SafeArea(child: SkeletonList(count: 7));
    }
    final error = friendsAsync.error ?? expensesAsync.error;
    if (error != null) {
      return SafeArea(
        child: StateMessage(icon: Icons.error_outline_rounded, title: "Couldn't load your dashboard", message: '$error', color: AppColors.danger),
      );
    }
    final friends = friendsAsync.value ?? const [];
    final expenses = expensesAsync.value ?? const [];
    final totals = dashboardTotals(friends);

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {},
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
          children: [
            Row(
              children: [
                AppAvatar(name: name, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Good morning', style: AppText.caption),
                      Text(firstName, style: AppText.title),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: () => Navigator.pushNamed(context, Routes.notifications),
                  // Red dot only while there is at least one unread notification.
                  icon: Badge(
                    smallSize: 8,
                    isLabelVisible: unreadCount > 0,
                    child: const Icon(Icons.notifications_none_rounded),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            AppCard(
              gradient: AppGradients.brand,
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total balance', style: AppText.label.copyWith(color: Colors.white70)),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('${totals.total >= 0 ? '+' : ''}${ref.money(totals.total)}',
                        style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(height: 4),
                  Text(totals.total >= 0 ? 'You are owed overall' : 'You owe overall', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(child: _pill('You owe', ref.money(totals.owe))),
                      const SizedBox(width: 10),
                      Expanded(child: _pill('You are owed', ref.money(totals.owed))),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: _action(Icons.handshake_rounded, 'Settle up', Routes.settleUp)),
                const SizedBox(width: 12),
                Expanded(child: _action(Icons.account_balance_wallet_rounded, 'Balances', Routes.balances)),
                const SizedBox(width: 12),
                Expanded(child: _action(Icons.insights_rounded, 'Reports', Routes.reports)),
              ],
            ),
            const SizedBox(height: 24),
            SectionHeader('Recent activity', action: 'See all', onAction: () => Navigator.pushNamed(context, Routes.history)),
            const SizedBox(height: 4),
            if (expenses.isEmpty)
              const StateMessage(icon: Icons.receipt_long_outlined, title: 'No expenses yet', message: 'Add your first expense to get started.')
            else
              for (final e in expenses.take(4))
                ListRow(
                  leading: IconTile(categoryIcon(e.category)),
                  title: e.title,
                  subtitle: '${e.group} · ${e.date}',
                  trailing: BalanceText(e.yourNet),
                  onTap: () => Navigator.pushNamed(context, Routes.expenseDetails, arguments: e.id),
                ),
          ],
        ),
      ),
    );
  }

  Widget _pill(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
            ),
          ],
        ),
      );

  Widget _action(IconData icon, String label, String route) => AppCard(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        onTap: () => Navigator.pushNamed(context, route),
        child: Column(
          children: [
            IconTile(icon),
            const SizedBox(height: 8),
            Text(label, style: AppText.caption.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      );
}

IconData categoryIcon(String c) => switch (c) {
      'Food' => Icons.restaurant_rounded,
      'Transport' => Icons.directions_car_rounded,
      'Utilities' => Icons.bolt_rounded,
      'Entertainment' => Icons.movie_rounded,
      'Shopping' => Icons.shopping_bag_rounded,
      _ => Icons.receipt_long_rounded,
    };

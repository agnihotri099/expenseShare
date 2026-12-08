import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/auth_widgets.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../core/constants.dart';
import '../models/firestore_models.dart';
import '../models/models.dart';
import '../providers/auth_providers.dart';
import '../providers/data_providers.dart';
import '../services/group_repository.dart';
import '../widgets/app_widgets.dart';
import 'home_screen.dart' show categoryIcon;
import 'expense_screens.dart' show AddExpenseArgs;
import '../providers/currency_provider.dart';

class GroupsTab extends ConsumerWidget {
  const GroupsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupsAsync = ref.watch(groupsProvider);
    return Scaffold(
      appBar: ScreenBar('Groups', showBack: false, actions: [
        IconButton(
          icon: const Icon(Icons.group_add_rounded),
          onPressed: () => Navigator.pushNamed(context, Routes.createGroup),
        ),
      ]),
      body: groupsAsync.when(
        loading: () => const SkeletonList(count: 5),
        error: (e, _) => StateMessage(icon: Icons.error_outline_rounded, title: "Couldn't load groups", message: '$e', color: AppColors.danger),
        data: (data) {
          if (data.isEmpty) {
            return StateMessage(
              icon: Icons.groups_outlined,
              title: 'No groups yet',
              message: 'Create a group for trips, flatmates or events.',
              actionLabel: 'Create group',
              onAction: () => Navigator.pushNamed(context, Routes.createGroup),
            );
          }
          // One shared panel with ruled rows instead of a card per group.
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              Column(
                  children: [
                    for (final g in data)
                      ListRow(
                        leading: IconTile(
                            switch (g.type) { 'Trip' => Icons.flight_takeoff_rounded, 'Home' => Icons.home_rounded, _ => Icons.groups_rounded },
                            size: 48),
                        title: g.name,
                        subtitle: '${g.members.length + 1} members · ${g.type}',
                        trailing: BalanceText(g.balance, currency: g.currency),
                        onTap: () => Navigator.pushNamed(context, Routes.groupDetails, arguments: g),
                      ),
                  ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class CreateGroupScreen extends ConsumerStatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  ConsumerState<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends ConsumerState<CreateGroupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  String _type = 'Trip';
  /// Chosen currency for this group; null = not touched, so it follows the primary currency.
  String? _currency;
  final Set<String> _selected = {};
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit(List<Person> friends) async {
    if (!_form.currentState!.validate()) return;
    if (_selected.isEmpty) {
      showToast(context, 'Add at least one member', error: true);
      return;
    }
    final me = ref.read(currentUserProvider);
    if (me == null) return;
    if (_selected.length > GroupRepository.maxMembersPerWrite - 1) {
      showToast(context, 'Choose up to ${GroupRepository.maxMembersPerWrite - 1} friends now; you can add more later.', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      final memberInfo = <String, GroupMemberInfo>{me.uid: GroupMemberInfo(me.displayName, me.email)};
      for (final f in friends) {
        if (_selected.contains(f.id)) memberInfo[f.id] = GroupMemberInfo(f.name, f.email);
      }
      await ref.read(groupRepositoryProvider).createGroup(
            name: _name.text,
            type: _type,
            createdBy: me.uid,
            memberInfo: memberInfo,
            currency: _currency ?? ref.read(currencyProvider).code,
          );
      if (!mounted) return;
      showToast(context, 'Group "${_name.text.trim()}" created');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showToast(context, "Couldn't create group. Check your connection and try again.", error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final friendsAsync = ref.watch(linkedFriendsProvider);
    final friends = friendsAsync.value ?? const <Person>[];
    return Scaffold(
      appBar: const ScreenBar('Create group'),
      body: FormScroll(
        children: [
          Form(
            key: _form,
            child: AppTextField(
              label: 'Group name',
              hint: 'e.g. Goa Trip',
              maxLength: 50,
              controller: _name,
              prefixIcon: Icons.edit_outlined,
              validator: (v) {
                final t = v?.trim() ?? '';
                if (t.length < 2) return 'Enter at least 2 characters';
                if (t.length > 50) return 'Max 50 characters';
                return null;
              },
            ),
          ),
          const SizedBox(height: 18),
          Text('Type', style: AppText.label),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final t in ['Trip', 'Home', 'Couple', 'Other'])
                AppChoiceChip(label: Text(t), selected: _type == t, onSelected: (_) => setState(() => _type = t)),
            ],
          ),
          const SizedBox(height: 24),
          Text('Currency', style: AppText.label),
          const SizedBox(height: 4),
          Text(
            'All expenses in this group use this currency and it can\'t be changed later. '
            'Your primary currency (${ref.watch(currencyProvider).code}) stays in Settings.',
            style: AppText.caption,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in currencies)
                AppChoiceChip(
                  label: Text('${c[0]} · ${c[2]}'),
                  selected: (_currency ?? ref.watch(currencyProvider).code) == c[0],
                  onSelected: (_) => setState(() => _currency = c[0]),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Text('Add members', style: AppText.label),
          const SizedBox(height: 4),
          if (friendsAsync.isLoading)
            const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Center(child: CircularProgressIndicator()))
          else if (friends.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text('Add a friend first — only friends with an ExpenseShare account can join a group.', style: AppText.muted),
            )
          else
            for (final f in friends)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _selected.contains(f.id),
                onChanged: (v) => setState(() => v == true ? _selected.add(f.id) : _selected.remove(f.id)),
                secondary: AppAvatar(name: f.name, size: 40),
                title: Text(f.name, style: AppText.body),
                subtitle: Text(f.email, style: AppText.caption),
              ),
          const SizedBox(height: 16),
          PrimaryButton(label: 'Create group', loading: _loading, onPressed: () => _submit(friends)),
        ],
      ),
    );
  }
}

class GroupDetailsScreen extends ConsumerWidget {
  const GroupDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final passed = ModalRoute.of(context)?.settings.arguments as Group?;
    final groupsAsync = ref.watch(groupsProvider);
    final g = groupsAsync.value?.firstWhere((x) => x.id == passed?.id, orElse: () => passed ?? const Group('', '', 'Other', [], 0)) ?? passed;
    if (g == null || g.id.isEmpty) {
      return Scaffold(body: StateMessage(icon: Icons.error_outline_rounded, title: 'Group not found', message: 'This group may have been deleted.'));
    }
    final expensesAsync = ref.watch(groupExpensesUiProvider(g.id));
    return Scaffold(
      appBar: ScreenBar(g.name, actions: [
        IconButton(icon: const Icon(Icons.people_alt_rounded), onPressed: () => Navigator.pushNamed(context, Routes.groupMembers, arguments: g)),
        PopupMenuButton<String>(
          onSelected: (v) {
            if (v == 'leave') _confirmLeave(context, ref, g);
          },
          itemBuilder: (_) => [PopupMenuItem(value: 'leave', child: Text('Leave group', style: TextStyle(color: AppColors.danger)))],
        ),
      ]),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.band,
              border: const Border(top: BorderSide(color: AppColors.cyan, width: 3)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    '${g.balance == 0 ? 'All settled up' : (g.balance > 0 ? 'You are owed' : 'You owe')} · ${ref.watch(currencyForGroupProvider(g.id)).code}',
                    style: AppText.label.copyWith(color: Colors.white.withValues(alpha: 0.92))),
                const SizedBox(height: 4),
                Text(ref.moneyIn(g.currency, g.balance), style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: AppColors.light, width: 1.5),
                        minimumSize: const Size(48, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.button)),
                      ),
                      onPressed: () => Navigator.pushNamed(context, Routes.settleUp),
                      child: const Text('Settle up', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: AppColors.light, width: 1.5),
                        minimumSize: const Size(48, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.button)),
                      ),
                      onPressed: () => Navigator.pushNamed(context, Routes.balances),
                      child: const Text('Balances', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ]),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
          const SizedBox(height: 24),
          const SectionHeader('Expenses'),
          expensesAsync.when(
            loading: () => const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: CircularProgressIndicator())),
            error: (e, _) => Padding(padding: const EdgeInsets.symmetric(vertical: 24), child: Text('Couldn\'t load expenses: $e', style: AppText.muted)),
            data: (groupExpenses) {
              if (groupExpenses.isEmpty) {
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('0', style: TextStyle(color: AppColors.light, fontSize: 72, fontWeight: FontWeight.w800, height: 1)),
                      SizedBox(height: 6),
                      Text('No expenses in this group yet. Tap "Add expense" to create one.', style: AppText.muted),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  for (final e in groupExpenses)
                    ListRow(
                      leading: IconTile(categoryIcon(e.category)),
                      title: e.title,
                      subtitle: '${e.payer} paid ${ref.moneyIn(e.currency, e.amount)} · ${e.date}',
                      trailing: Icon(Icons.chevron_right_rounded, color: AppColors.slate),
                      onTap: () => Navigator.pushNamed(context, Routes.expenseDetails, arguments: e.id),
                    ),
                ],
              );
            },
          ),
              ],
            ),
          ),
        ],
      ),
      // Docked full-width bar, same as Home: no floating action button.
      bottomNavigationBar: Material(
        color: AppColors.accentFill,
        child: SafeArea(
          top: false,
          child: InkWell(
            onTap: () => Navigator.pushNamed(context, Routes.addExpense, arguments: AddExpenseArgs(group: g)),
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
      ),
    );
  }

  void _confirmLeave(BuildContext context, WidgetRef ref, Group group) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Leave group?'),
        content: const Text('You can only leave once your balance in this group is settled.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              if (group.balance.abs() > 0.004) {
                showToast(context, 'Settle your balance before leaving', error: true);
                return;
              }
              final me = ref.read(currentUserProvider);
              if (me == null) return;
              try {
                await ref.read(groupRepositoryProvider).removeMember(groupId: group.id, uid: me.uid);
                if (!context.mounted) return;
                Navigator.pop(context);
                showToast(context, 'You left ${group.name}');
              } catch (_) {
                if (context.mounted) showToast(context, "Couldn't leave the group. Try again.", error: true);
              }
            },
            child: Text('Leave', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }
}

class GroupMembersScreen extends ConsumerWidget {
  const GroupMembersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = (ModalRoute.of(context)?.settings.arguments as Group?);
    if (g == null) {
      return Scaffold(body: StateMessage(icon: Icons.error_outline_rounded, title: 'Group not found', message: 'This group may have been deleted.'));
    }
    final me = ref.watch(currentUserProvider);
    final balancesAsync = ref.watch(groupMemberBalancesProvider(g.id));
    final balances = balancesAsync.value ?? const <String, double>{};
    return Scaffold(
      appBar: ScreenBar('${g.name} members', actions: [
        IconButton(icon: const Icon(Icons.person_add_alt_1_rounded), onPressed: () => Navigator.pushNamed(context, Routes.addFriend)),
      ]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          ListRow(
            leading: AppAvatar(name: me?.displayName ?? 'You'),
            title: 'You',
            subtitle: me?.email ?? '',
            trailing: StatusBadge(text: 'Member', color: AppColors.primary),
          ),
          for (final m in g.members)
            ListRow(
              leading: AppAvatar(name: m.name),
              title: m.name,
              subtitle: m.email,
              trailing: BalanceText(balances[m.id] ?? 0, currency: g.currency),
            ),
        ],
      ),
    );
  }
}

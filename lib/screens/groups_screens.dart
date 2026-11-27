import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/auth_widgets.dart';
import '../core/routes.dart';
import '../core/theme.dart';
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
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
            itemCount: data.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final g = data[i];
              return AppCard(
                onTap: () => Navigator.pushNamed(context, Routes.groupDetails, arguments: g),
                child: Row(
                  children: [
                    IconTile(switch (g.type) { 'Trip' => Icons.flight_takeoff_rounded, 'Home' => Icons.home_rounded, _ => Icons.groups_rounded }, size: 52),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(g.name, style: AppText.title.copyWith(fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 2),
                          Text('${g.members.length + 1} members · ${g.type}', style: AppText.muted.copyWith(fontSize: 13)),
                        ],
                      ),
                    ),
                    BalanceText(g.balance),
                  ],
                ),
              );
            },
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
          const Text('Type', style: AppText.label),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final t in ['Trip', 'Home', 'Couple', 'Other'])
                ChoiceChip(label: Text(t), selected: _type == t, onSelected: (_) => setState(() => _type = t)),
            ],
          ),
          const SizedBox(height: 24),
          const Text('Add members', style: AppText.label),
          const SizedBox(height: 4),
          if (friendsAsync.isLoading)
            const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Center(child: CircularProgressIndicator()))
          else if (friends.isEmpty)
            const Padding(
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
      return const Scaffold(body: StateMessage(icon: Icons.error_outline_rounded, title: 'Group not found', message: 'This group may have been deleted.'));
    }
    final expensesAsync = ref.watch(groupExpensesUiProvider(g.id));
    return Scaffold(
      appBar: ScreenBar(g.name, actions: [
        IconButton(icon: const Icon(Icons.people_alt_rounded), onPressed: () => Navigator.pushNamed(context, Routes.groupMembers, arguments: g)),
        PopupMenuButton<String>(
          onSelected: (v) {
            if (v == 'leave') _confirmLeave(context, ref, g);
          },
          itemBuilder: (_) => const [PopupMenuItem(value: 'leave', child: Text('Leave group', style: TextStyle(color: AppColors.danger)))],
        ),
      ]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        children: [
          AppCard(
            gradient: AppGradients.deep,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(g.balance == 0 ? 'All settled up' : (g.balance > 0 ? 'You are owed' : 'You owe'),
                    style: AppText.label.copyWith(color: Colors.white70)),
                const SizedBox(height: 4),
                Text(ref.money(g.balance), style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () => Navigator.pushNamed(context, Routes.settleUp),
                      child: const Text('Settle up'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () => Navigator.pushNamed(context, Routes.balances),
                      child: const Text('Balances'),
                    ),
                  ),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionHeader('Expenses'),
          expensesAsync.when(
            loading: () => const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: CircularProgressIndicator())),
            error: (e, _) => Padding(padding: const EdgeInsets.symmetric(vertical: 24), child: Text('Couldn\'t load expenses: $e', style: AppText.muted)),
            data: (groupExpenses) {
              if (groupExpenses.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text('No expenses in this group yet. Tap "Add expense" to create one.', style: AppText.muted),
                );
              }
              return Column(
                children: [
                  for (final e in groupExpenses)
                    ListRow(
                      leading: IconTile(categoryIcon(e.category)),
                      title: e.title,
                      subtitle: '${e.payer} paid ${ref.money(e.amount)} · ${e.date}',
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.slate),
                      onTap: () => Navigator.pushNamed(context, Routes.expenseDetails, arguments: e.id),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, Routes.addExpense, arguments: AddExpenseArgs(group: g)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add expense'),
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
            child: const Text('Leave', style: TextStyle(color: AppColors.danger)),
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
      return const Scaffold(body: StateMessage(icon: Icons.error_outline_rounded, title: 'Group not found', message: 'This group may have been deleted.'));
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
            trailing: const StatusBadge(text: 'Member', color: AppColors.primary),
          ),
          for (final m in g.members)
            ListRow(
              leading: AppAvatar(name: m.name),
              title: m.name,
              subtitle: m.email,
              trailing: BalanceText(balances[m.id] ?? 0),
            ),
        ],
      ),
    );
  }
}

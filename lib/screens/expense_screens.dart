import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/auth_widgets.dart';
import '../core/constants.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../models/firestore_models.dart';
import '../models/models.dart';
import '../providers/auth_providers.dart';
import '../providers/data_providers.dart';
import '../widgets/app_widgets.dart';
import 'home_screen.dart' show categoryIcon;


/// Navigation arguments for [AddExpenseScreen]: either creating a new
/// expense (optionally pre-scoped to a [group]) or editing an existing one.
class AddExpenseArgs {
  final Group? group;
  final ExpenseDoc? editing;
  const AddExpenseArgs({this.group, this.editing});
}

class ExpenseDraft {
  String title = '';
  double amount = 0;
  String category = 'Food';
  Person? payer;
  List<Person> participants = [];
  Group? group;
  String? editingId;
}

class AddExpenseScreen extends ConsumerStatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _amount = TextEditingController();
  final _draft = ExpenseDraft();
  bool _seeded = false;

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _seed(AddExpenseArgs args, Person me) {
    if (_seeded) return;
    _seeded = true;
    _draft.group = args.group;
    final editing = args.editing;
    if (editing != null) {
      _draft.editingId = editing.id;
      _draft.title = editing.description;
      _draft.amount = editing.amount;
      _draft.category = editing.category;
      _title.text = editing.description;
      _amount.text = editing.amount.toStringAsFixed(2);
      if (editing.payers.isNotEmpty) {
        final p = editing.payers.first;
        _draft.payer = Person(p.uid, p.uid == me.id ? me.name : p.name, '', 0);
      }
      _draft.participants = editing.participants.map((p) => Person(p.uid, p.uid == me.id ? me.name : p.name, '', 0)).toList();
    } else {
      _draft.payer = me;
      _draft.participants = [me];
    }
  }

  void _next(List<Person> options) {
    if (!_form.currentState!.validate()) return;
    _draft
      ..title = _title.text.trim()
      ..amount = double.parse(_amount.text);
    Navigator.pushNamed(context, Routes.selectParticipants, arguments: _draft);
  }

  @override
  Widget build(BuildContext context) {
    final args = (ModalRoute.of(context)?.settings.arguments as AddExpenseArgs?) ?? const AddExpenseArgs();
    final me = ref.watch(currentUserProvider);
    final meAsPerson = me == null ? null : Person(me.uid, me.displayName, me.email, 0);
    if (meAsPerson == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    _seed(args, meAsPerson);

    final linkedFriends = ref.watch(linkedFriendsProvider).value ?? const <Person>[];
    final options = args.group != null ? [meAsPerson, ...args.group!.members] : [meAsPerson, ...linkedFriends];
    _draft.payer ??= meAsPerson;

    return Scaffold(
      appBar: ScreenBar(_draft.editingId == null ? 'Add expense' : 'Edit expense'),
      body: FormScroll(
        children: [
          Form(
            key: _form,
            child: Column(
              children: [
                AppTextField(
                  label: 'Description',
                  hint: 'e.g. Dinner at beach shack',
                  controller: _title,
                  prefixIcon: Icons.notes_rounded,
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.length < 2) return 'Enter at least 2 characters';
                    if (t.length > 100) return 'Max 100 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                AppTextField(
                  label: 'Amount',
                  hint: '0.00',
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  prefixIcon: Icons.attach_money_rounded,
                  validator: Validators.amount,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text('Category', style: AppText.label),
          const SizedBox(height: 10),
          StatefulBuilder(
            builder: (context, setLocal) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in categories)
                  ChoiceChip(
                    avatar: Icon(categoryIcon(c), size: 18),
                    label: Text(c),
                    selected: _draft.category == c,
                    onSelected: (_) => setLocal(() => _draft.category = c),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text('Paid by', style: AppText.label),
          const SizedBox(height: 8),
          StatefulBuilder(
            builder: (context, setLocal) => DropdownButtonFormField<String>(
              value: _draft.payer?.id ?? meAsPerson.id,
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.mist,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
              ),
              items: [for (final p in options) DropdownMenuItem(value: p.id, child: Text(p.id == meAsPerson.id ? 'You' : p.name))],
              onChanged: (v) => setLocal(() => _draft.payer = options.firstWhere((p) => p.id == v, orElse: () => meAsPerson)),
            ),
          ),
          const SizedBox(height: 28),
          PrimaryButton(label: 'Next: participants', icon: Icons.arrow_forward_rounded, onPressed: () => _next(options)),
        ],
      ),
    );
  }
}

class SelectParticipantsScreen extends ConsumerStatefulWidget {
  const SelectParticipantsScreen({super.key});

  @override
  ConsumerState<SelectParticipantsScreen> createState() => _SelectParticipantsScreenState();
}

class _SelectParticipantsScreenState extends ConsumerState<SelectParticipantsScreen> {
  Set<String>? _selected;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final draft = (ModalRoute.of(context)?.settings.arguments as ExpenseDraft?) ?? ExpenseDraft();
    final me = ref.watch(currentUserProvider);
    final meAsPerson = me == null ? null : Person(me.uid, me.displayName, me.email, 0);
    final linkedFriends = ref.watch(linkedFriendsProvider).value ?? const <Person>[];
    final allOptions = draft.group != null ? draft.group!.members : linkedFriends;
    _selected ??= draft.participants.isNotEmpty ? draft.participants.map((p) => p.id).toSet() : {if (meAsPerson != null) meAsPerson.id};
    final people = allOptions.where((f) => f.name.toLowerCase().contains(_query)).toList();

    return Scaffold(
      appBar: const ScreenBar('Who was involved?'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search people',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: AppColors.mist,
                contentPadding: EdgeInsets.zero,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),
          if (_selected!.length > 1)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  for (final sid in _selected!)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InputChip(
                        label: Text(sid == meAsPerson?.id ? 'You' : (allOptions.firstWhere((p) => p.id == sid, orElse: () => Person(sid, sid, '', 0)).name)),
                        onDeleted: sid == meAsPerson?.id ? null : () => setState(() => _selected!.remove(sid)),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: people.isEmpty
                ? const StateMessage(icon: Icons.search_off_rounded, title: 'No matches', message: 'Try a different name.')
                : ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      if (meAsPerson != null)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: true,
                          onChanged: null,
                          secondary: AppAvatar(name: meAsPerson.name, size: 40),
                          title: const Text('You', style: AppText.body),
                        ),
                      for (final f in people)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _selected!.contains(f.id),
                          onChanged: (v) => setState(() => v == true ? _selected!.add(f.id) : _selected!.remove(f.id)),
                          secondary: AppAvatar(name: f.name, size: 40),
                          title: Text(f.name, style: AppText.body),
                          subtitle: Text(f.email, style: AppText.caption),
                        ),
                    ],
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: PrimaryButton(
                label: 'Next: split (${_selected!.length})',
                onPressed: _selected!.length < 2
                    ? null
                    : () {
                        final all = [?meAsPerson, ...allOptions];
                        draft.participants = all.where((p) => _selected!.contains(p.id)).toList();
                        Navigator.pushNamed(context, Routes.splitExpense, arguments: draft);
                      },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum SplitMode { equal, exact, percent, shares }

class ExpenseSplittingScreen extends ConsumerStatefulWidget {
  const ExpenseSplittingScreen({super.key});

  @override
  ConsumerState<ExpenseSplittingScreen> createState() => _ExpenseSplittingScreenState();
}

class _ExpenseSplittingScreenState extends ConsumerState<ExpenseSplittingScreen> {
  SplitMode _mode = SplitMode.equal;
  final Map<String, TextEditingController> _inputs = {};
  bool _saving = false;

  TextEditingController _c(String id) => _inputs.putIfAbsent(id, () => TextEditingController());

  @override
  void dispose() {
    for (final c in _inputs.values) {
      c.dispose();
    }
    super.dispose();
  }

  double _val(String id) => double.tryParse(_c(id).text) ?? 0;

  /// Returns per-person amounts keyed by uid, or null when the inputs are invalid.
  Map<String, double>? _compute(ExpenseDraft d) {
    final people = d.participants.map((p) => p.id).toList();
    final total = d.amount;
    final cents = (total * 100).round();
    switch (_mode) {
      case SplitMode.equal:
        return _distribute(people, {for (final p in people) p: 1}, cents);
      case SplitMode.shares:
        final w = {for (final p in people) p: _val(p)};
        if (w.values.fold<double>(0, (a, b) => a + b) <= 0) return null;
        return _distribute(people, w, cents);
      case SplitMode.percent:
        final sum = people.fold<double>(0, (a, p) => a + _val(p));
        if ((sum - 100).abs() > 0.001) return null;
        return _distribute(people, {for (final p in people) p: _val(p)}, cents);
      case SplitMode.exact:
        final amounts = {for (final p in people) p: _val(p)};
        final sum = amounts.values.fold<double>(0, (a, b) => a + b);
        return ((sum - total).abs() < 0.005) ? amounts : null;
    }
  }

  /// Largest-remainder rounding so the parts always add up to the total.
  Map<String, double> _distribute(List<String> people, Map<String, double> weights, int cents) {
    final totalW = weights.values.fold<double>(0, (a, b) => a + b);
    final base = <String, int>{};
    final rem = <String, double>{};
    var used = 0;
    for (final p in people) {
      final exact = cents * weights[p]! / totalW;
      base[p] = exact.floor();
      rem[p] = exact - exact.floor();
      used += base[p]!;
    }
    final order = [...people]..sort((a, b) => rem[b]!.compareTo(rem[a]!));
    for (var i = 0; i < cents - used; i++) {
      base[order[i % order.length]] = base[order[i % order.length]]! + 1;
    }
    return {for (final p in people) p: base[p]! / 100};
  }

  String _hint() => switch (_mode) {
        SplitMode.exact => 'Amount',
        SplitMode.percent => '%',
        SplitMode.shares => 'Shares',
        SplitMode.equal => '',
      };

  String? _error(ExpenseDraft d) {
    if (_compute(d) != null) return null;
    final sum = d.participants.fold<double>(0, (a, p) => a + _val(p.id));
    return switch (_mode) {
      SplitMode.exact => 'Amounts total ${money(sum)} but the bill is ${money(d.amount)}',
      SplitMode.percent => 'Percentages total ${sum.toStringAsFixed(1)}% — must be 100%',
      SplitMode.shares => 'Enter at least one share',
      SplitMode.equal => null,
    };
  }

  Future<void> _save(ExpenseDraft d, Map<String, double> result) async {
    final me = ref.read(currentUserProvider);
    if (me == null) return;
    setState(() => _saving = true);
    try {
      final payer = d.payer ?? Person(me.uid, me.displayName, me.email, 0);
      final payers = [ExpensePayer(payer.id, payer.id == me.uid ? me.displayName : payer.name, d.amount)];
      final participants = d.participants
          .map((p) => ExpenseParticipant(p.id, p.id == me.uid ? me.displayName : p.name, result[p.id] ?? 0))
          .toList();
      final repo = ref.read(expenseRepositoryProvider);
      if (d.editingId != null) {
        await repo.updateExpense(
          id: d.editingId!,
          description: d.title,
          category: d.category,
          amount: d.amount,
          splitType: _mode.name,
          payers: payers,
          participants: participants,
        );
      } else {
        await repo.createExpense(
          groupId: d.group?.id,
          groupName: d.group?.name ?? 'Friends',
          description: d.title,
          category: d.category,
          amount: d.amount,
          splitType: _mode.name,
          payers: payers,
          participants: participants,
          createdBy: me.uid,
        );
      }
      if (!mounted) return;
      showToast(context, d.editingId != null ? 'Expense updated' : 'Expense saved');
      Navigator.popUntil(context, (r) => r.settings.name == Routes.home || r.isFirst);
    } catch (e) {
      if (mounted) showToast(context, "Couldn't save expense. Check your connection and try again.", error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = (ModalRoute.of(context)?.settings.arguments as ExpenseDraft?) ?? ExpenseDraft();
    final result = _compute(d);
    final err = _error(d);
    return Scaffold(
      appBar: const ScreenBar('Split expense'),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              children: [
                AppCard(
                  child: Row(
                    children: [
                      const IconTile(Icons.receipt_long_rounded),
                      const SizedBox(width: 12),
                      Expanded(child: Text(d.title.isEmpty ? 'Expense' : d.title, style: AppText.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      Text(money(d.amount), style: AppText.title.copyWith(color: AppColors.primary)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SegmentedButton<SplitMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: SplitMode.equal, label: Text('Equal')),
                    ButtonSegment(value: SplitMode.exact, label: Text('Exact')),
                    ButtonSegment(value: SplitMode.percent, label: Text('%')),
                    ButtonSegment(value: SplitMode.shares, label: Text('Shares')),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (s) => setState(() => _mode = s.first),
                ),
                const SizedBox(height: 16),
                for (final p in d.participants)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        AppAvatar(name: p.name, size: 40),
                        const SizedBox(width: 12),
                        Expanded(child: Text(p.name, style: AppText.body, maxLines: 1, overflow: TextOverflow.ellipsis)),
                        if (_mode != SplitMode.equal)
                          SizedBox(
                            width: 84,
                            child: TextField(
                              controller: _c(p.id),
                              onChanged: (_) => setState(() {}),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              textAlign: TextAlign.end,
                              decoration: InputDecoration(
                                hintText: _hint(),
                                isDense: true,
                                filled: true,
                                fillColor: AppColors.mist,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                              ),
                            ),
                          ),
                        SizedBox(
                          width: 78,
                          child: Text(result == null ? '—' : money(result[p.id]!),
                              textAlign: TextAlign.end, style: AppText.body.copyWith(fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ),
                  ),
                if (err != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(children: [
                      const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(err, style: AppText.caption.copyWith(color: AppColors.danger))),
                    ]),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: PrimaryButton(label: 'Save expense', loading: _saving, onPressed: result == null ? null : () => _save(d, result)),
            ),
          ),
        ],
      ),
    );
  }
}

class ExpenseDetailsScreen extends ConsumerWidget {
  const ExpenseDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ModalRoute.of(context)?.settings.arguments as String?;
    if (id == null) {
      return const Scaffold(body: StateMessage(icon: Icons.error_outline_rounded, title: 'Expense not found', message: 'Nothing to show here.'));
    }
    final docAsync = ref.watch(expenseDocProvider(id));
    final me = ref.watch(currentUserProvider);

    return docAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: StateMessage(icon: Icons.error_outline_rounded, title: "Couldn't load expense", message: '$e', color: AppColors.danger)),
      data: (e) {
        if (e == null) {
          return const Scaffold(body: StateMessage(icon: Icons.delete_outline_rounded, title: 'Expense deleted', message: 'This expense no longer exists.'));
        }
        final myUid = me?.uid;
        return Scaffold(
          appBar: ScreenBar('Expense', actions: [
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () {
                final group = ref.read(groupsProvider).value?.firstWhere((g) => g.id == e.groupId, orElse: () => const Group('', '', 'Other', [], 0));
                Navigator.pushNamed(context, Routes.addExpense,
                    arguments: AddExpenseArgs(editing: e, group: (group != null && group.id.isNotEmpty) ? group : null));
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
              onPressed: () => showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Delete expense?'),
                  content: const Text('Balances for everyone involved will be recalculated.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                    TextButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        await ref.read(expenseRepositoryProvider).softDelete(e.id);
                        if (!context.mounted) return;
                        Navigator.pop(context);
                        showToast(context, 'Expense deleted');
                      },
                      child: const Text('Delete', style: TextStyle(color: AppColors.danger)),
                    ),
                  ],
                ),
              ),
            ),
          ]),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              Center(child: IconTile(categoryIcon(e.category), size: 72)),
              const SizedBox(height: 16),
              Text(e.description, style: AppText.h2, textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(money(e.amount), style: AppText.h1.copyWith(color: AppColors.primary, fontSize: 38), textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text('${e.groupId == null ? 'Friends' : e.groupName} · ${e.category}', style: AppText.muted, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              AppCard(
                child: Column(
                  children: [
                    for (final p in e.payers)
                      ListRow(
                        leading: AppAvatar(name: p.uid == myUid ? 'You' : p.name, size: 36),
                        title: '${p.uid == myUid ? 'You' : p.name} paid',
                        subtitle: money(p.amount),
                      ),
                    const Divider(color: AppColors.border),
                    for (final p in e.participants)
                      ListRow(
                        leading: AppAvatar(name: p.uid == myUid ? 'You' : p.name, size: 36),
                        title: p.uid == myUid ? 'You' : p.name,
                        subtitle: '${e.splitType[0].toUpperCase()}${e.splitType.substring(1)} split',
                        trailing: Text(money(p.share), style: AppText.body.copyWith(fontWeight: FontWeight.w800)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

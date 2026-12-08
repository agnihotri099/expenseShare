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

/// One person's contribution towards paying a bill.
class PayerShare {
  final Person person;
  final double amount;
  const PayerShare(this.person, this.amount);
}

class ExpenseDraft {
  String title = '';
  double amount = 0;
  String category = 'Food';
  Person? payer;
  /// Set when several people paid; empty means [payer] paid everything.
  List<PayerShare> payers = [];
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
      Person named(String uid, String name) => Person(uid, uid == me.id ? me.name : name, '', 0);
      if (editing.payers.isNotEmpty) {
        final p = editing.payers.first;
        _draft.payer = named(p.uid, p.name);
      }
      if (editing.payers.length > 1) {
        _draft.payers = [for (final p in editing.payers) PayerShare(named(p.uid, p.name), p.amount)];
      }
      _draft.participants = editing.participants.map((p) => named(p.uid, p.name)).toList();
    } else {
      _draft.payer = me;
      _draft.participants = [me];
    }
  }

  void _next() {
    if (!_form.currentState!.validate()) return;
    final total = double.parse(_amount.text);
    // Changing the bill invalidates previously entered per-person payments.
    if ((total - _draft.amount).abs() > 0.004) _draft.payers = [];
    _draft
      ..title = _title.text.trim()
      ..amount = total;
    Navigator.pushNamed(context, Routes.paidBy, arguments: _draft);
  }

  @override
  Widget build(BuildContext context) {
    final args = (ModalRoute.of(context)?.settings.arguments as AddExpenseArgs?) ?? const AddExpenseArgs();
    final me = ref.watch(currentUserProvider);
    final meAsPerson = me == null ? null : Person(me.uid, me.displayName, me.email, 0);
    if (meAsPerson == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    _seed(args, meAsPerson);
    _draft.payer ??= meAsPerson;

    return Scaffold(
      appBar: ScreenBar(_draft.editingId == null ? 'Add expense' : 'Edit expense'),
      body: FormScroll(
        children: [
          const _StepHeader(step: 1, title: 'Expense details'),
          const SizedBox(height: 20),
          Form(
            key: _form,
            child: Column(
              children: [
                AppTextField(
                  label: 'Description',
                  maxLength: 100,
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
                  label: 'Amount (${ref.watch(currencyForGroupProvider(_draft.group?.id)).code})',
                  hint: '${ref.watch(currencyForGroupProvider(_draft.group?.id)).symbol} 0.00',
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  prefixIcon: Icons.payments_outlined,
                  validator: Validators.amount,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Category', style: AppText.label),
          const SizedBox(height: 10),
          StatefulBuilder(
            builder: (context, setLocal) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in categories)
                  ChoiceChip(
                    showCheckmark: false,
                    backgroundColor: AppColors.surface,
                    selectedColor: AppColors.accentFill,
                    side: BorderSide(color: _draft.category == c ? (AppColors.dark ? AppColors.light : AppColors.accentFill) : AppColors.outline, width: _draft.category == c && AppColors.dark ? 2 : 1.25),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.button)),
                    visualDensity: VisualDensity.standard,
                    labelStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _draft.category == c ? Colors.white : AppColors.ink),
                    avatar: Icon(categoryIcon(c), size: 18, color: _draft.category == c ? Colors.white : AppColors.accent),
                    label: Text(c),
                    selected: _draft.category == c,
                    onSelected: (_) => setLocal(() => _draft.category = c),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          PrimaryButton(label: 'Next: who paid?', icon: Icons.arrow_forward_rounded, onPressed: _next),
        ],
      ),
    );
  }
}

/// "Step n of 4" header shared by the add-expense flow so each screen asks
/// exactly one question.
class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.step, required this.title});
  final int step;
  final String title;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Text('STEP $step OF 4', style: AppText.caption.copyWith(fontWeight: FontWeight.w800, color: AppColors.primary)),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              children: [
                for (var i = 1; i <= 4; i++) ...[
                  Expanded(
                    child: Container(
                      height: 5,
                      decoration: BoxDecoration(
                        color: i <= step ? AppColors.primary : AppColors.border,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                  if (i < 4) const SizedBox(width: 4),
                ],
              ],
            ),
          ),
        ],
      );
}

// ── Step 2: who paid? ───────────────────────────────────────────────────────
//
// Deliberately its own screen, separate from "who was involved" (step 3):
// this one is only about who handed over money and how much.

class PaidByScreen extends ConsumerStatefulWidget {
  const PaidByScreen({super.key});

  @override
  ConsumerState<PaidByScreen> createState() => _PaidByScreenState();
}

class _PaidByScreenState extends ConsumerState<PaidByScreen> {
  ExpenseDraft? _draft;
  bool _multi = false;
  String? _single; // payer id in "one person" mode
  final Set<String> _ids = {};
  final Map<String, TextEditingController> _amounts = {};

  TextEditingController _ctl(String id) => _amounts.putIfAbsent(id, () => TextEditingController());
  double _value(String id) => double.tryParse(_ctl(id).text.trim()) ?? 0;

  @override
  void dispose() {
    for (final c in _amounts.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _init(ExpenseDraft d, Person me) {
    if (_draft != null) return;
    _draft = d;
    _single = d.payer?.id ?? me.id;
    if (d.payers.length > 1) {
      _multi = true;
      for (final p in d.payers) {
        _ids.add(p.person.id);
        _ctl(p.person.id).text = p.amount.toStringAsFixed(2);
      }
    }
  }

  List<Person> _options(ExpenseDraft d, Person me) {
    final base = d.group != null ? [me, ...d.group!.members] : [me, ...(ref.watch(linkedFriendsProvider).value ?? const <Person>[])];
    // Keep payers of an edited expense selectable even if they left the group.
    final extra = [for (final p in d.payers) p.person, ?d.payer].where((e) => !base.any((o) => o.id == e.id));
    final seen = <String>{};
    return [...base, ...extra].where((p) => seen.add(p.id)).toList();
  }

  void _setMode(bool multi, Person me, ExpenseDraft d) {
    setState(() {
      _multi = multi;
      if (multi && _ids.isEmpty) {
        final first = _single ?? me.id;
        _ids.add(first);
        _ctl(first).text = d.amount.toStringAsFixed(2);
      }
    });
  }

  void _splitEvenly(List<Person> selected, double total) {
    if (selected.isEmpty || total <= 0) return;
    final cents = (total * 100).round();
    final base = cents ~/ selected.length;
    final extra = cents % selected.length;
    setState(() {
      for (var i = 0; i < selected.length; i++) {
        _ctl(selected[i].id).text = ((base + (i < extra ? 1 : 0)) / 100).toStringAsFixed(2);
      }
    });
  }

  void _next(ExpenseDraft d, List<Person> options) {
    final fmt = ref.read(currencyForGroupProvider(d.group?.id));
    if (!_multi) {
      d.payer = options.firstWhere((p) => p.id == _single, orElse: () => options.first);
      d.payers = [];
    } else {
      final payers = [
        for (final p in options)
          if (_ids.contains(p.id) && _value(p.id) > 0) PayerShare(p, _value(p.id)),
      ];
      if (payers.isEmpty) {
        showToast(context, 'Tick who paid and enter their amounts.', error: true);
        return;
      }
      final paid = payers.fold<double>(0, (a, p) => a + p.amount);
      if (((paid - d.amount) * 100).round() != 0) {
        showToast(context, 'Payments total ${fmt.format(paid)} but the bill is ${fmt.format(d.amount)}.', error: true);
        return;
      }
      if (payers.length == 1) {
        d.payer = payers.first.person; // one payer who paid it all
        d.payers = [];
      } else {
        d.payer = payers.first.person;
        d.payers = payers;
      }
    }
    Navigator.pushNamed(context, Routes.selectParticipants, arguments: d);
  }

  @override
  Widget build(BuildContext context) {
    final d = (ModalRoute.of(context)?.settings.arguments as ExpenseDraft?) ?? ExpenseDraft();
    final user = ref.watch(currentUserProvider);
    if (user == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final me = Person(user.uid, user.displayName, user.email, 0);
    _init(d, me);
    final fmt = ref.watch(currencyForGroupProvider(d.group?.id));
    final options = _options(d, me);

    final selected = options.where((p) => _ids.contains(p.id)).toList();
    final paid = selected.fold<double>(0, (a, p) => a + _value(p.id));
    final remaining = d.amount - paid;
    final balanced = (remaining * 100).round() == 0;

    return Scaffold(
      appBar: const ScreenBar('Who paid?'),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              children: [
                const _StepHeader(step: 2, title: 'Who paid?'),
                const SizedBox(height: 16),
                AppCard(
                  child: Row(
                    children: [
                      IconTile(Icons.receipt_long_rounded),
                      const SizedBox(width: 12),
                      Expanded(child: Text(d.title.isEmpty ? 'Expense' : d.title, style: AppText.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      Text(fmt.format(d.amount), style: AppText.title.copyWith(color: AppColors.primary)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: false, label: Text('One person'), icon: Icon(Icons.person_rounded)),
                    ButtonSegment(value: true, label: Text('Multiple people'), icon: Icon(Icons.groups_rounded)),
                  ],
                  selected: {_multi},
                  onSelectionChanged: (s) => _setMode(s.first, me, d),
                ),
                const SizedBox(height: 12),
                if (!_multi) ...[
                  Text('Who paid the full bill?', style: AppText.muted),
                  const SizedBox(height: 4),
                  for (final p in options)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: AppAvatar(name: p.name, size: 40),
                      title: Text(p.id == me.id ? 'You' : p.name, style: AppText.body),
                      trailing: Icon(
                        _single == p.id ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                        color: _single == p.id ? AppColors.primary : AppColors.slate,
                      ),
                      onTap: () => setState(() => _single = p.id),
                    ),
                ] else ...[
                  Text('Tick everyone who paid and enter how much each person paid.', style: AppText.muted),
                  const SizedBox(height: 4),
                  for (final p in options)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Checkbox(
                            value: _ids.contains(p.id),
                            onChanged: (v) => setState(() => v == true ? _ids.add(p.id) : _ids.remove(p.id)),
                          ),
                          Expanded(child: Text(p.id == me.id ? 'You' : p.name, style: AppText.body, maxLines: 1, overflow: TextOverflow.ellipsis)),
                          SizedBox(
                            width: 120,
                            child: TextField(
                              controller: _ctl(p.id),
                              enabled: _ids.contains(p.id),
                              onChanged: (_) => setState(() {}),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              textAlign: TextAlign.end,
                              decoration: InputDecoration(
                                hintText: '0.00',
                                prefixText: '${fmt.symbol} ',
                                isDense: true,
                                filled: true,
                                fillColor: AppColors.mist,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          balanced
                              ? 'Paid ${fmt.format(paid)} — matches the bill'
                              : remaining > 0
                                  ? '${fmt.format(remaining)} still to assign'
                                  : '${fmt.format(remaining)} over the bill',
                          style: AppText.caption.copyWith(color: balanced ? AppColors.success : AppColors.danger),
                        ),
                      ),
                      TextButton(
                        onPressed: selected.length < 2 ? null : () => _splitEvenly(selected, d.amount),
                        child: const Text('Split evenly'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: PrimaryButton(
                label: 'Next: who was involved?',
                icon: Icons.arrow_forward_rounded,
                onPressed: (_multi && !balanced) ? null : () => _next(d, options),
              ),
            ),
          ),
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
    // Start with everyone who paid (step 2) already ticked, plus anyone chosen
    // earlier or on the expense being edited. They can still be unticked.
    _selected ??= {
      if (meAsPerson != null) meAsPerson.id,
      ...draft.participants.map((p) => p.id),
      if (draft.payers.isNotEmpty) ...draft.payers.map((p) => p.person.id) else ?draft.payer?.id,
    };
    final people = allOptions.where((f) => f.name.toLowerCase().contains(_query)).toList();

    return Scaffold(
      appBar: const ScreenBar('Who was involved?'),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: _StepHeader(step: 3, title: 'Who was involved?'),
          ),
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
                ? StateMessage(icon: Icons.search_off_rounded, title: 'No matches', message: 'Try a different name.')
                : ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      if (meAsPerson != null)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: true,
                          onChanged: null,
                          secondary: AppAvatar(name: meAsPerson.name, size: 40),
                          title: Text('You', style: AppText.body),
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
  bool _submitted = false; // set synchronously: a second tap in the same frame must not start another save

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

  String? _error(ExpenseDraft d, Map<String, double>? computed) {
    if (computed != null) return null;
    final sum = d.participants.fold<double>(0, (a, p) => a + _val(p.id));
    return switch (_mode) {
      SplitMode.exact => 'Amounts total ${ref.read(currencyForGroupProvider(d.group?.id)).format(sum)} but the bill is ${ref.read(currencyForGroupProvider(d.group?.id)).format(d.amount)}',
      SplitMode.percent => 'Percentages total ${sum.toStringAsFixed(1)}% — must be 100%',
      SplitMode.shares => 'Enter at least one share',
      SplitMode.equal => null,
    };
  }

  Future<void> _save(ExpenseDraft d, Map<String, double> result) async {
    final me = ref.read(currentUserProvider);
    if (me == null || _submitted) return;
    _submitted = true;
    setState(() => _saving = true);
    try {
      final payer = d.payer ?? Person(me.uid, me.displayName, me.email, 0);
      final payers = d.payers.isNotEmpty
          ? [for (final p in d.payers) ExpensePayer(p.person.id, p.person.id == me.uid ? me.displayName : p.person.name, p.amount)]
          : [ExpensePayer(payer.id, payer.id == me.uid ? me.displayName : payer.name, d.amount)];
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
      _submitted = false; // allow a retry after a failure
      if (mounted) showToast(context, "Couldn't save expense. Check your connection and try again.", error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = (ModalRoute.of(context)?.settings.arguments as ExpenseDraft?) ?? ExpenseDraft();
    final result = _compute(d);
    final err = _error(d, result);
    return Scaffold(
      appBar: const ScreenBar('Split expense'),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              children: [
                const _StepHeader(step: 4, title: 'Split'),
                const SizedBox(height: 16),
                AppCard(
                  child: Row(
                    children: [
                      IconTile(Icons.receipt_long_rounded),
                      const SizedBox(width: 12),
                      Expanded(child: Text(d.title.isEmpty ? 'Expense' : d.title, style: AppText.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      Text(ref.watch(currencyForGroupProvider(d.group?.id)).format(d.amount), style: AppText.title.copyWith(color: AppColors.primary)),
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
                          child: Text(result == null ? '—' : ref.watch(currencyForGroupProvider(d.group?.id)).format(result[p.id]!),
                              textAlign: TextAlign.end, style: AppText.body.copyWith(fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ),
                  ),
                if (err != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(children: [
                      Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 18),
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
      return Scaffold(body: StateMessage(icon: Icons.error_outline_rounded, title: 'Expense not found', message: 'Nothing to show here.'));
    }
    final docAsync = ref.watch(expenseDocProvider(id));
    final me = ref.watch(currentUserProvider);

    return docAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: StateMessage(icon: Icons.error_outline_rounded, title: "Couldn't load expense", message: '$e', color: AppColors.danger)),
      data: (e) {
        if (e == null) {
          return Scaffold(body: StateMessage(icon: Icons.delete_outline_rounded, title: 'Expense deleted', message: 'This expense no longer exists.'));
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
            if (e.createdBy == myUid)
            IconButton(
              icon: Icon(Icons.delete_outline_rounded, color: AppColors.danger),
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
                      child: Text('Delete', style: TextStyle(color: AppColors.danger)),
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
              Text(ref.watch(currencyForGroupProvider(e.groupId)).format(e.amount), style: AppText.h1.copyWith(color: AppColors.primary, fontSize: 38), textAlign: TextAlign.center),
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
                        subtitle: ref.watch(currencyForGroupProvider(e.groupId)).format(p.amount),
                      ),
                    Divider(color: AppColors.border),
                    for (final p in e.participants)
                      ListRow(
                        leading: AppAvatar(name: p.uid == myUid ? 'You' : p.name, size: 36),
                        title: p.uid == myUid ? 'You' : p.name,
                        subtitle: '${e.splitType[0].toUpperCase()}${e.splitType.substring(1)} split',
                        trailing: Text(ref.watch(currencyForGroupProvider(e.groupId)).format(p.share), style: AppText.body.copyWith(fontWeight: FontWeight.w800)),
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

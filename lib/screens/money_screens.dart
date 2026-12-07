import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../providers/auth_providers.dart';
import '../providers/data_providers.dart';
import '../widgets/app_widgets.dart';
import '../providers/currency_provider.dart';

class BalancesScreen extends ConsumerStatefulWidget {
  const BalancesScreen({super.key});

  @override
  ConsumerState<BalancesScreen> createState() => _BalancesScreenState();
}

class _BalancesScreenState extends ConsumerState<BalancesScreen> {
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final friendsAsync = ref.watch(friendsProvider);
    return Scaffold(
      appBar: const ScreenBar('Balances'),
      body: friendsAsync.when(
        loading: () => const SkeletonList(count: 6),
        error: (e, _) => StateMessage(
          icon: Icons.error_outline_rounded,
          title: "Couldn't load balances",
          message: '$e',
          color: AppColors.danger,
        ),
        data: (friends) {
          final owe = friends.where((f) => f.balance < 0).fold<double>(0, (a, f) => a + f.balance.abs());
          final owed = friends.where((f) => f.balance > 0).fold<double>(0, (a, f) => a + f.balance);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Row(
                  children: [
                    Expanded(child: _summary('You owe', owe, AppColors.ink)),
                    Container(width: 1, height: 52, margin: const EdgeInsets.symmetric(horizontal: 12), color: AppColors.border),
                    Expanded(child: _summary('You are owed', owed, AppColors.accent)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final f in ['All', 'You owe', 'Owed to you'])
                        AppChoiceChip(
                          label: Text(f),
                          selected: _filter == f,
                          onSelected: (_) => setState(() => _filter = f),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: () {
                  if (friends.isEmpty || friends.every((p) => p.balance == 0)) {
                    return StateMessage(
                      icon: Icons.verified_rounded,
                      title: 'All settled up',
                      message: 'Nobody owes anything right now.',
                      color: AppColors.accent,
                    );
                  }
                  final list = friends.where((p) => switch (_filter) {
                    'You owe' => p.balance < 0,
                    'Owed to you' => p.balance > 0,
                    _ => true,
                  }).toList();
                  if (list.isEmpty) {
                    return StateMessage(
                      icon: Icons.filter_alt_off_rounded,
                      title: 'Nothing here',
                      message: 'No balances match this filter.',
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                    itemCount: list.length,
                    itemBuilder: (_, i) => ListRow(
                      leading: AppAvatar(name: list[i].name),
                      title: list[i].name,
                      subtitle: list[i].balance == 0 ? 'Settled' : 'Tap to settle up',
                      trailing: BalanceText(list[i].balance),
                      onTap: () => Navigator.pushNamed(
                        context,
                        Routes.settleUp,
                        arguments: list[i],
                      ),
                    ),
                  );
                }(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _summary(String label, double v, Color c) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.caption),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            ref.money(v),
            style: TextStyle(color: c, fontSize: 28, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );
}

class SettleUpScreen extends ConsumerStatefulWidget {
  const SettleUpScreen({super.key});

  @override
  ConsumerState<SettleUpScreen> createState() => _SettleUpScreenState();
}

class _SettleUpScreenState extends ConsumerState<SettleUpScreen> {
  final _amount = TextEditingController();
  String _method = 'Cash';
  bool _loading = false;
  Person? _person;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_person == null) {
      _person = ModalRoute.of(context)?.settings.arguments as Person?;
      if (_person != null) {
        _amount.text = _person!.balance.abs().toStringAsFixed(2);
      }
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final p = _person;
    if (p == null) return;
    final v = double.tryParse(_amount.text);
    final invalid = Validators.amount(_amount.text);
    if (p.balance == 0) {
      setState(() => _error = 'You are already settled up with ${p.name}');
      return;
    }
    if (v == null || invalid != null) {
      setState(() => _error = invalid ?? 'Enter a valid amount');
      return;
    }
    if (v > p.balance.abs() + 0.001) {
      setState(() => _error = 'Amount exceeds outstanding balance of ${ref.read(currencyProvider).format(p.balance)}');
      return;
    }
    final me = ref.read(currentUserProvider);
    if (me == null || _loading) return;
    if (p.balance > 0) {
      // Only the payer can record a payment: nobody can record "X paid me" on someone else's behalf.
      setState(() => _error = '${p.name} owes you. They record the payment when they pay you.');
      return;
    }
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      final cents = (v * 100).round();
      await ref.read(settlementRepositoryProvider).recordSettlement(
            fromUid: me.uid,
            fromName: me.displayName,
            toUid: p.id,
            toName: p.name,
            amount: cents / 100,
          );
      if (!mounted) return;
      showToast(context, 'Recorded ${ref.read(currencyProvider).format(cents / 100)} with ${p.name}');
      Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => _error = "Couldn't record the payment. Check your connection and try again.");
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final friendsAsync = ref.watch(friendsProvider);
    final p = _person ??
        friendsAsync.value?.firstWhere(
          (f) => f.balance != 0,
          orElse: () => const Person('', 'Unknown', '', 0),
        );
    if (p == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final youPay = p.balance < 0;
    final me = ref.watch(currentUserProvider);
    final myName = me?.displayName ?? 'You';
    return Scaffold(
      appBar: const ScreenBar('Settle up'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AppAvatar(name: youPay ? myName : p.name, size: 48),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Icon(Icons.arrow_forward_rounded, color: AppColors.accent),
                    ),
                    AppAvatar(name: youPay ? p.name : myName, size: 48),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  p.balance == 0
                      ? 'You are settled up with ${p.name}'
                      : (youPay ? 'You pay ${p.name}' : '${p.name} pays you'),
                  style: AppText.h2,
                ),
                const SizedBox(height: 4),
                Text('Outstanding ${ref.money(p.balance)}', style: AppText.muted),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AppTextField(
            label: 'Amount (partial payments allowed)',
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            prefixIcon: Icons.attach_money_rounded,
            validator: Validators.amount,
            onChanged: (_) => setState(() => _error = null),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                style: AppText.caption.copyWith(color: AppColors.danger),
              ),
            ),
          const SizedBox(height: 20),
          Text('Payment method', style: AppText.label),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in ['Cash', 'UPI', 'Bank transfer', 'PayPal'])
                AppChoiceChip(
                  label: Text(m),
                  selected: _method == m,
                  onSelected: (_) => setState(() => _method = m),
                ),
            ],
          ),
          const SizedBox(height: 28),
          PrimaryButton(
            label: 'Record payment',
            icon: Icons.check_circle_outline_rounded,
            loading: _loading,
            onPressed: _confirm,
          ),
        ],
      ),
    );
  }
}

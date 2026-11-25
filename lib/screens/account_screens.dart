import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/auth_providers.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../core/constants.dart';
import '../widgets/app_widgets.dart';

class ProfileTab extends ConsumerWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final busy = ref.watch(authControllerProvider);
    return Scaffold(
      appBar: const ScreenBar('Profile', showBack: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                AppAvatar(name: user?.displayName ?? 'User', size: 84),
                const SizedBox(height: 12),
                Text(
                  user?.displayName ?? 'User',
                  style: AppText.h2,
                  textAlign: TextAlign.center,
                ),
                Text(user?.email ?? '', style: AppText.muted),
                const SizedBox(height: 16),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _tile(
            context,
            Icons.notifications_none_rounded,
            'Notifications',
            Routes.notifications,
          ),
          _tile(
            context,
            Icons.history_rounded,
            'Transaction history',
            Routes.history,
          ),
          _tile(
            context,
            Icons.insights_rounded,
            'Reports & analytics',
            Routes.reports,
          ),
          _tile(
            context,
            Icons.currency_exchange_rounded,
            'Currency',
            Routes.currency,
          ),
          _tile(context, Icons.settings_outlined, 'Settings', Routes.settings),
          const SizedBox(height: 16),
          SecondaryButton(
            label: busy.busy == AuthAction.signOut ? 'Signing out…' : 'Log out',
            icon: Icons.logout_rounded,
            onPressed: busy.isBusy
                ? null
                : () async {
                    final result = await ref
                        .read(authControllerProvider.notifier)
                        .signOut();
                    if (!context.mounted || result.cancelled) return;
                    if (!result.ok)
                      return showToast(context, result.error!, error: true);
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      Routes.login,
                      (_) => false,
                    );
                  },
          ),
        ],
      ),
    );
  }

  Widget _tile(
    BuildContext context,
    IconData icon,
    String title,
    String route,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      onTap: () => Navigator.pushNamed(context, route),
      child: ListRow(
        leading: IconTile(icon, size: 40),
        title: title,
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.slate,
        ),
      ),
    ),
  );
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _push = true;
  bool _email = false;
  bool _reminders = true;
  bool _biometric = false;
  String _theme = 'Light';

  Widget _group(String title, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title, style: AppText.caption),
        ),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(children: children),
        ),
      ],
    ),
  );

  Widget _switch(String title, String sub, bool v, ValueChanged<bool> on) =>
      SwitchListTile(
        value: v,
        onChanged: on,
        title: Text(title, style: AppText.body),
        subtitle: Text(sub, style: AppText.caption),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const ScreenBar('Settings'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          _group('NOTIFICATIONS', [
            _switch(
              'Push notifications',
              'Expense and settlement activity',
              _push,
              (v) => setState(() => _push = v),
            ),
            _switch(
              'Email digest',
              'Weekly summary of balances',
              _email,
              (v) => setState(() => _email = v),
            ),
            _switch(
              'Payment reminders',
              'Nudge when a balance is overdue',
              _reminders,
              (v) => setState(() => _reminders = v),
            ),
          ]),
          _group('APPEARANCE', [
            Padding(
              padding: const EdgeInsets.all(12),
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'Light', label: Text('Light')),
                  ButtonSegment(value: 'Dark', label: Text('Dark')),
                  ButtonSegment(value: 'System', label: Text('System')),
                ],
                selected: {_theme},
                onSelectionChanged: (s) => setState(() => _theme = s.first),
              ),
            ),
          ]),
          _group('SECURITY', [
            _switch(
              'Biometric unlock',
              'Require fingerprint or Face ID',
              _biometric,
              (v) => setState(() => _biometric = v),
            ),
            ListTile(
              title: const Text('Change password', style: AppText.body),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.pushNamed(context, Routes.forgot),
            ),
          ]),
          _group('ACCOUNT', [
            ListTile(
              title: const Text(
                'Delete account',
                style: TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
              leading: const Icon(
                Icons.delete_forever_outlined,
                color: AppColors.danger,
              ),
              onTap: () => showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Delete account?'),
                  content: const Text(
                    'This permanently removes your data. Settle all balances first.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              ),
            ),
          ]),
          const Center(
            child: Text('ExpenseShare v1.0.0', style: AppText.caption),
          ),
        ],
      ),
    );
  }
}

class CurrencySettingsScreen extends StatefulWidget {
  const CurrencySettingsScreen({super.key});

  @override
  State<CurrencySettingsScreen> createState() => _CurrencySettingsScreenState();
}

class _CurrencySettingsScreenState extends State<CurrencySettingsScreen> {
  String _primary = 'USD';
  bool _multi = true;
  bool _auto = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ScreenBar(
        'Currency',
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => showToast(context, 'Exchange rates updated'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          const Text('Primary currency', style: AppText.label),
          const SizedBox(height: 8),
          for (final c in currencies)
            RadioListTile<String>(
              value: c[0],
              groupValue: _primary,
              onChanged: (v) => setState(() => _primary = v!),
              title: Text('${c[0]} · ${c[1]}', style: AppText.body),
              secondary: Text(c[2], style: AppText.title),
              contentPadding: EdgeInsets.zero,
            ),
          const Divider(color: AppColors.border),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _multi,
            onChanged: (v) => setState(() => _multi = v),
            title: const Text('Multi-currency expenses', style: AppText.body),
            subtitle: const Text(
              'Amounts convert to your primary currency',
              style: AppText.caption,
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _auto,
            onChanged: (v) => setState(() => _auto = v),
            title: const Text('Auto-update rates', style: AppText.body),
            subtitle: const Text(
              'Last updated 2 hours ago',
              style: AppText.caption,
            ),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Save',
            onPressed: () {
              showToast(context, 'Primary currency set to $_primary');
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}

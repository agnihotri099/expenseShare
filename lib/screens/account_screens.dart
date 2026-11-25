import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/auth_providers.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../core/constants.dart';
import '../services/auth_repository.dart';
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
                const SizedBox(height: 10),
                // ── username & phone chips ──────────────────────────────
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    if (user?.username != null)
                      _InfoChip(
                        icon: Icons.alternate_email_rounded,
                        label: '@${user!.username!}',
                        color: AppColors.primary,
                      )
                    else
                      _InfoChip(
                        icon: Icons.alternate_email_rounded,
                        label: 'No username yet',
                        color: AppColors.slate,
                      ),
                    if (user?.phone != null)
                      _InfoChip(
                        icon: Icons.phone_iphone_rounded,
                        label: user!.phone!,
                        color: AppColors.success,
                      )
                    else
                      _InfoChip(
                        icon: Icons.phone_iphone_rounded,
                        label: 'No phone linked',
                        color: AppColors.slate,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                TextButton.icon(
                  onPressed: () => Navigator.pushNamed(context, Routes.editProfile),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit profile', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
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

// Small label chip used in the profile card.
class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _InfoChip({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withValues(alpha: 0.25)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 5),
        Text(label, style: AppText.caption.copyWith(color: color, fontWeight: FontWeight.w600)),
      ],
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

// ── Edit Profile Screen ──────────────────────────────────────────────────────
//
// Lets the signed-in user:
//   • Change their username  (calls claimUsername → Firestore transaction)
//   • Link / change a verified mobile number via SMS OTP
//     (calls beginPhoneVerification → confirmPhoneVerification)

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _username;
  late final TextEditingController _phone;
  final _code = TextEditingController();

  String? _verificationId; // non-null once OTP is sent
  bool _busy = false;
  bool _otpSent = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _username = TextEditingController(text: user?.username ?? '');
    _phone = TextEditingController(text: user?.phone ?? '');
  }

  @override
  void dispose() {
    _username.dispose();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final repo = ref.read(authRepositoryProvider);
      if (repo is! AccountSetupRepository) {
        showToast(context, 'Profile update unavailable. Please try again later.', error: true);
        return;
      }
      final auth = repo as AccountSetupRepository;

      // ── Step 1: save username if changed ───────────────────────────────────
      final newUsername = _username.text.trim();
      final currentUser = ref.read(currentUserProvider);
      if (newUsername.isNotEmpty && newUsername != (currentUser?.username ?? '')) {
        await auth.claimUsername(newUsername);
        ref.invalidate(authStateProvider);
        if (mounted) showToast(context, 'Username updated!');
      }

      // ── Step 2a: initiate phone OTP if phone changed and not in OTP flow ──
      final newPhone = _phone.text.trim();
      if (!_otpSent && newPhone.isNotEmpty && newPhone != (currentUser?.phone ?? '')) {
        final id = await auth.beginPhoneVerification(newPhone);
        if (!mounted) return;
        if (id != null) {
          setState(() {
            _verificationId = id;
            _otpSent = true;
          });
          showToast(context, 'Verification code sent to $newPhone');
          return; // wait for user to enter OTP before navigating back
        }
      }

      // ── Step 2b: confirm OTP ───────────────────────────────────────────────
      if (_otpSent && _verificationId != null) {
        await auth.confirmPhoneVerification(_verificationId!, _code.text.trim());
        ref.invalidate(authStateProvider);
        if (mounted) showToast(context, 'Mobile number verified!');
      }

      if (mounted) Navigator.pop(context);
    } on AuthFailure catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } catch (_) {
      if (mounted) showToast(context, 'Could not update profile. Please try again.', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const ScreenBar('Edit profile'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Username ──────────────────────────────────────────────────
              const SectionHeader('USERNAME'),
              const SizedBox(height: 8),
              AppTextField(
                label: 'Username',
                hint: 'e.g. alex_smith',
                controller: _username,
                prefixIcon: Icons.alternate_email_rounded,
                readOnly: _otpSent,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null; // optional
                  if (!RegExp(r'^[a-zA-Z0-9_.]{3,20}$').hasMatch(v.trim())) {
                    return 'Use 3–20 letters, numbers, dots, or underscores';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 6),
              Text(
                'Your unique handle. Others can find you by @username.',
                style: AppText.caption,
              ),
              const SizedBox(height: 24),

              // ── Phone ─────────────────────────────────────────────────────
              const SectionHeader('MOBILE NUMBER'),
              const SizedBox(height: 8),
              if (!_otpSent) ...[
                AppTextField(
                  label: 'Mobile number',
                  hint: '+14155552671',
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  prefixIcon: Icons.phone_iphone_rounded,
                  validator: (v) {
                    final phone = v?.trim() ?? '';
                    if (phone.isEmpty) return null; // optional
                    if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone)) {
                      return 'Use international format, e.g. +14155552671';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 6),
                Text(
                  'Used for OTP sign-in and account recovery. Include country code.',
                  style: AppText.caption,
                ),
              ] else ...[
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(Icons.phone_iphone_rounded, color: AppColors.primary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text(_phone.text.trim(), style: AppText.body)),
                      TextButton(
                        onPressed: _busy ? null : () => setState(() { _otpSent = false; _verificationId = null; }),
                        child: const Text('Change'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'SMS verification code',
                  hint: '6-digit code',
                  controller: _code,
                  keyboardType: TextInputType.number,
                  prefixIcon: Icons.sms_outlined,
                  validator: (v) => _otpSent && (v?.trim().length ?? 0) < 6 ? 'Enter the 6-digit code from SMS' : null,
                ),
              ],

              const SizedBox(height: 32),
              PrimaryButton(
                label: _otpSent ? 'Verify & save' : 'Save changes',
                loading: _busy,
                onPressed: _busy ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

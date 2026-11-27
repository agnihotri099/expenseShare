import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/auth_widgets.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../providers/auth_providers.dart';
import '../services/auth_repository.dart';
import '../widgets/app_widgets.dart';
import '../widgets/phone_link_section.dart';

/// Post-login onboarding shown to every signed-in user without a username.
///
/// Step 1 — username (required, cannot be skipped).
/// Step 2 — mobile number (optional, with "Skip for now").
class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  bool _saving = false;
  bool _phoneBusy = false;
  bool _usernameDone = false;

  @override
  void dispose() {
    _username.dispose();
    super.dispose();
  }

  void _goHome() => Navigator.pushNamedAndRemoveUntil(context, Routes.home, (_) => false);

  Future<void> _saveUsername() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    final repo = ref.read(authRepositoryProvider);
    if (repo is! AccountSetupRepository) {
      showToast(context, 'Username setup is unavailable right now.', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await (repo as AccountSetupRepository).claimUsername(_username.text);
      ref.invalidate(authStateProvider);
      if (!mounted) return;
      // Users who already have a verified number skip the optional step.
      if (ref.read(authRepositoryProvider).currentUser?.phone != null) return _goHome();
      setState(() => _usernameDone = true);
    } on AuthFailure catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } catch (_) {
      if (mounted) showToast(context, 'Could not save your username. Please try again.', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    final result = await ref.read(authControllerProvider.notifier).signOut();
    if (!mounted || result.cancelled) return;
    if (!result.ok) return showToast(context, result.error!, error: true);
    Navigator.pushNamedAndRemoveUntil(context, Routes.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final busy = _saving || _phoneBusy || ref.watch(authControllerProvider).isBusy;
    return PopScope(
      canPop: false, // Username is mandatory; there is no way back into the app without it.
      child: Scaffold(
        body: AuthBackdrop(
          child: FormScroll(
            children: [
              _StepIndicator(current: _usernameDone ? 1 : 0),
              const SizedBox(height: 24),
              if (!_usernameDone) ..._usernameStep(busy) else ..._phoneStep(busy),
              const SizedBox(height: 24),
              Center(
                child: TextButton(
                  onPressed: busy ? null : _signOut,
                  child: const Text('Use a different account', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _usernameStep(bool busy) => [
        const IconTile(Icons.alternate_email_rounded, size: 64),
        const SizedBox(height: 24),
        const Text('Choose a username', style: AppText.h1),
        const SizedBox(height: 8),
        const Text(
          'Your username is how friends find and add you on ExpenseShare. You need one to continue.',
          style: AppText.muted,
        ),
        const SizedBox(height: 28),
        Form(
          key: _form,
          child: AppTextField(
            label: 'Username',
            hint: 'e.g. alex_smith',
            controller: _username,
            maxLength: 20,
            prefixIcon: Icons.alternate_email_rounded,
            validator: (v) {
              final value = v?.trim() ?? '';
              if (value.isEmpty) return 'Username is required';
              if (!RegExp(r'^[a-zA-Z0-9_]{3,20}$').hasMatch(value)) {
                return 'Use 3–20 letters, numbers, or underscores';
              }
              return null;
            },
          ),
        ),
        const SizedBox(height: 6),
        const Text('Must be unique. Letters are saved in lowercase.', style: AppText.caption),
        const SizedBox(height: 24),
        PrimaryButton(
          label: 'Continue',
          loading: _saving,
          onPressed: busy ? null : _saveUsername,
        ),
      ];

  List<Widget> _phoneStep(bool busy) => [
        const IconTile(Icons.phone_iphone_rounded, size: 64),
        const SizedBox(height: 24),
        const Text('Add your mobile number', style: AppText.h1),
        const SizedBox(height: 8),
        const Text(
          'Optional. Friends can find you by number, and you can use it to sign in.',
          style: AppText.muted,
        ),
        const SizedBox(height: 28),
        PhoneLinkSection(
          onLinked: (_) => _goHome(),
          onBusyChanged: (v) => setState(() => _phoneBusy = v),
        ),
        const SizedBox(height: 12),
        SecondaryButton(
          label: 'Skip for now',
          onPressed: busy ? null : _goHome,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, size: 18, color: AppColors.primary),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'You can add or update your mobile number later in the Profile section.',
                  style: AppText.caption,
                ),
              ),
            ],
          ),
        ),
      ];
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.current});
  final int current;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (var i = 0; i < 2; i++) ...[
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 6,
                decoration: BoxDecoration(
                  color: i <= current ? AppColors.primary : AppColors.border,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
            if (i == 0) const SizedBox(width: 8),
          ],
        ],
      );
}

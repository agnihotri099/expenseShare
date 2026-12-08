import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/auth_widgets.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../providers/auth_providers.dart';
import '../widgets/app_widgets.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  static const _cooldownSeconds = 60;
  Timer? _poll;
  Timer? _tick;
  int _cooldown = _cooldownSeconds;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _startCooldown();
    _poll = Timer.periodic(const Duration(seconds: 4), (_) => _check(silent: true));
  }

  @override
  void dispose() {
    _poll?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _tick?.cancel();
    setState(() => _cooldown = _cooldownSeconds);
    _tick = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  Future<void> _check({bool silent = false}) async {
    if (_checking) return;
    _checking = true;
    if (!silent) setState(() {});
    try {
      final user = await ref.read(authControllerProvider.notifier).refreshVerification();
      if (!mounted) return;
      if (user != null && user.emailVerified) {
        showToast(context, 'Email verified. Welcome!');
        Navigator.pushNamedAndRemoveUntil(context, Routes.forUser(user), (_) => false);
      } else if (!silent) {
        showToast(context, 'Not verified yet. Open the link in your email first.', error: true);
      }
    } catch (_) {
      if (!silent && mounted) showToast(context, 'Could not check right now. Try again.', error: true);
    } finally {
      _checking = false;
      if (mounted && !silent) setState(() {});
    }
  }

  Future<void> _resend() async {
    final result = await ref.read(authControllerProvider.notifier).resendVerification();
    if (!mounted || result.cancelled) return;
    if (result.ok) {
      showToast(context, 'Verification email sent');
      _startCooldown();
    } else {
      showToast(context, result.error!, error: true);
    }
  }

  Future<void> _useDifferentAccount() async {
    final result = await ref.read(authControllerProvider.notifier).signOut();
    if (!mounted || result.cancelled) return;
    if (!result.ok) return showToast(context, result.error!, error: true);
    Navigator.pushNamedAndRemoveUntil(context, Routes.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final busy = ref.watch(authControllerProvider);
    return Scaffold(
      body: AuthBackdrop(
        poster: false,
        child: FormScroll(
          children: [
            IconTile(Icons.mark_email_unread_rounded, size: 64),
            const SizedBox(height: 24),
            Text('Verify your email', style: AppText.h1),
            const SizedBox(height: 8),
            Text(
              'We sent a verification link to ${user?.email ?? 'your email'}. Open it, then come back here.',
              style: AppText.muted,
            ),
            const SizedBox(height: 28),
            PrimaryButton(
              label: "I've verified my email",
              loading: _checking,
              onPressed: busy.isBusy ? null : _check,
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              label: _cooldown > 0 ? 'Resend in ${_cooldown}s' : 'Resend Verification Email',
              onPressed: (_cooldown > 0 || busy.isBusy) ? null : _resend,
            ),
            const SizedBox(height: 20),
            Center(
              child: TextButton(
                onPressed: busy.isBusy ? null : _useDifferentAccount,
                child: const Text('Use a different account', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 8),
            Text('Tip: check your spam folder if you cannot find the email.', style: AppText.caption),
          ],
        ),
      ),
    );
  }
}

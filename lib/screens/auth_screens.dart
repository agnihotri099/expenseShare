import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/auth_widgets.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../providers/auth_providers.dart';
import '../services/auth_repository.dart' show googleOnlyMessage;
import '../widgets/app_widgets.dart';

// ---------------------------------------------------------------------------
// Sign-up screen (AUTH-001)
// ---------------------------------------------------------------------------

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _terms = false;
  double _strength = 0;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _updateStrength(String v) {
    var s = 0.0;
    if (v.length >= 8) s += 0.34;
    if (RegExp(r'[A-Z]').hasMatch(v) && RegExp(r'[a-z]').hasMatch(v)) s += 0.33;
    if (RegExp(r'\d').hasMatch(v) || RegExp(r'[^A-Za-z0-9]').hasMatch(v)) s += 0.33;
    setState(() => _strength = s);
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!_terms) {
      showToast(context, 'Please accept the Terms & Privacy Policy', error: true);
      return;
    }
    final result = await ref
        .read(authControllerProvider.notifier)
        .signUp(_name.text.trim(), _email.text.trim(), _password.text);
    if (!mounted || result.cancelled) return;
    if (!result.ok) return showToast(context, result.error!, error: true);
    // After sign-up the user must verify their email (AUTH-001).
    Navigator.pushNamedAndRemoveUntil(context, Routes.verifyEmail, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(authControllerProvider);
    final strengthColor = _strength < 0.4 ? AppColors.danger : (_strength < 0.8 ? AppColors.warning : AppColors.success);
    final strengthLabel = _strength < 0.4 ? 'Weak' : (_strength < 0.8 ? 'Medium' : 'Strong');
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.night,
        foregroundColor: Colors.white,
        toolbarHeight: 48,
      ),
      body: AuthBackdrop(
        child: FormScroll(
          children: [
            Text('Create account', style: AppText.h1),
            const SizedBox(height: 8),
            Text('Join ExpenseShare and start splitting.', style: AppText.muted),
            const SizedBox(height: 28),
            Form(
              key: _form,
              child: Column(
                children: [
                  AppTextField(
                    label: 'Full name',
                    hint: 'Your name',
                    controller: _name,
                    prefixIcon: Icons.person_outline_rounded,
                    validator: (v) => (v == null || v.trim().length < 2) ? 'Enter at least 2 characters' : null,
                  ),
                  const SizedBox(height: 18),
                  AppTextField(
                    label: 'Email',
                    hint: 'you@example.com',
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: Icons.mail_outline_rounded,
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 18),
                  AppTextField(
                    label: 'Password',
                    hint: 'At least 8 characters',
                    controller: _password,
                    obscure: _obscure,
                    prefixIcon: Icons.lock_outline_rounded,
                    onChanged: _updateStrength,
                    validator: Validators.password,
                    suffix: IconButton(
                      icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  if (_password.text.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(value: _strength, minHeight: 6, color: strengthColor, backgroundColor: AppColors.border),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(strengthLabel, style: AppText.caption.copyWith(color: strengthColor, fontWeight: FontWeight.w700)),
                    ]),
                  ],
                  const SizedBox(height: 18),
                  AppTextField(
                    label: 'Confirm password',
                    hint: 'Re-enter password',
                    controller: _confirm,
                    obscure: _obscure,
                    prefixIcon: Icons.lock_outline_rounded,
                    validator: (v) => v != _password.text ? 'Passwords do not match.' : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(value: _terms, onChanged: (v) => setState(() => _terms = v ?? false)),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text('I agree to the Terms of Service and Privacy Policy', style: AppText.muted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Create account',
              loading: busy.busy == AuthAction.signUp,
              onPressed: busy.isBusy ? null : _submit,
            ),
            const SizedBox(height: 24),
            Center(
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Text('Already have an account? Sign in',
                    style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Forgot-password screen (AUTH-003)
// ---------------------------------------------------------------------------

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _sent = false;
  int _cooldown = 0;
  bool _googleAccount = false; // this email signs in with Google only

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    final result = await ref
        .read(authControllerProvider.notifier)
        .sendPasswordReset(_email.text.trim());
    if (!mounted || result.cancelled) return;
    if (result.error == googleOnlyMessage) {
      setState(() => _googleAccount = true);
      return;
    }
    if (!result.ok) return showToast(context, result.error!, error: true);
    setState(() {
      _sent = true;
      _cooldown = 30;
    });
    while (mounted && _cooldown > 0) {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) setState(() => _cooldown--);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(authControllerProvider);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.night,
        foregroundColor: Colors.white,
        toolbarHeight: 48,
      ),
      body: AuthBackdrop(
        child: FormScroll(
          children: [
            IconTile(Icons.lock_reset_rounded, size: 64),
            const SizedBox(height: 24),
            Text(_sent ? 'Check your inbox' : 'Reset password', style: AppText.h1),
            const SizedBox(height: 8),
            Text(
              _sent
                  ? 'We sent a reset link to ${_email.text.trim()}. It expires in 24 hours.'
                  : 'Enter the email linked to your account and we will send you a reset link.',
              style: AppText.muted,
            ),
            const SizedBox(height: 28),
            if (!_sent) ...[
              Form(
                key: _form,
                child: AppTextField(
                  label: 'Email',
                  hint: 'you@example.com',
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: Icons.mail_outline_rounded,
                  validator: Validators.email,
                  onChanged: (_) {
                    if (_googleAccount) setState(() => _googleAccount = false);
                  },
                ),
              ),
              if (_googleAccount) ...[
                const SizedBox(height: 16),
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(Icons.g_mobiledata_rounded, size: 30, color: AppColors.primary),
                        SizedBox(width: 8),
                        Expanded(child: Text('Google account', style: AppText.title)),
                      ]),
                      const SizedBox(height: 8),
                      Text(googleOnlyMessage, style: AppText.muted),
                      const SizedBox(height: 12),
                      SecondaryButton(
                        label: 'Back to sign in',
                        onPressed: () => Navigator.pushNamedAndRemoveUntil(context, Routes.login, (_) => false),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Send reset link',
                loading: busy.busy == AuthAction.reset,
                onPressed: busy.isBusy ? null : _send,
              ),
            ] else ...[
              PrimaryButton(
                label: 'Back to sign in',
                onPressed: () => Navigator.pushNamedAndRemoveUntil(context, Routes.login, (_) => false),
              ),
              const SizedBox(height: 12),
              SecondaryButton(
                label: _cooldown > 0 ? 'Resend in ${_cooldown}s' : 'Resend link',
                onPressed: (_cooldown > 0 || busy.isBusy) ? null : _send,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

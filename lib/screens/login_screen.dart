import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/auth_providers.dart';
import '../core/auth_widgets.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../widgets/app_widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _remember = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    final result = await ref
        .read(authControllerProvider.notifier)
        .signIn(_email.text, _password.text);
    _handle(result);
  }

  Future<void> _google() async {
    final result = await ref
        .read(authControllerProvider.notifier)
        .signInWithGoogle();
    _handle(result);
  }

  void _handle(AuthResult result) {
    if (!mounted || result.cancelled) return;
    if (!result.ok) return showToast(context, result.error!, error: true);
    Navigator.pushNamedAndRemoveUntil(
      context,
      Routes.forUser(result.user),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(authControllerProvider);
    return Scaffold(
      body: AuthBackdrop(
        child: FormScroll(
          children: [
            const BrandMark(),
            const SizedBox(height: 28),
            const Text('Welcome back', style: AppText.h1),
            const SizedBox(height: 8),
            const Text(
              'Sign in to continue splitting expenses.',
              style: AppText.muted,
            ),
            const SizedBox(height: 32),
            Form(
              key: _form,
              child: Column(
                children: [
                  AppTextField(
                    label: 'Email, username or mobile number',
                    hint: 'Email, Username or Mobile Number',
                    controller: _email,
                    keyboardType: TextInputType.text,
                    prefixIcon: Icons.person_outline_rounded,
                    validator: (value) {
                      final identifier = value?.trim() ?? '';
                      if (identifier.isEmpty) return 'Enter your email, username, or mobile number';
                      if (identifier.contains('@')) return Validators.email(identifier);
                      if (identifier.startsWith('+') && !RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(identifier)) {
                        return 'Enter a valid mobile number with country code';
                      }
                      if (!identifier.startsWith('+') && !RegExp(r'^[a-zA-Z0-9_.]{3,20}$').hasMatch(identifier)) {
                        return 'Enter a valid username';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 18),
                  AppTextField(
                    label: 'Password',
                    hint: 'Enter your password',
                    controller: _password,
                    obscure: _obscure,
                    prefixIcon: Icons.lock_outline_rounded,
                    validator: (v) => Validators.required(v, 'Password'),
                    suffix: IconButton(
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 20,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Checkbox(
                  value: _remember,
                  onChanged: (v) => setState(() => _remember = v ?? false),
                ),
                const Flexible(
                  child: Text(
                    'Remember me',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.muted,
                  ),
                ),
                Flexible(
                  child: TextButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, Routes.forgot),
                    child: const Text(
                      'Forgot password?',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            PrimaryButton(
              label: 'Login',
              loading: busy.busy == AuthAction.signIn,
              onPressed: busy.isBusy ? null : _submit,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(child: Divider(color: AppColors.border)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('or continue with', style: AppText.caption),
                ),
                const Expanded(child: Divider(color: AppColors.border)),
              ],
            ),
            const SizedBox(height: 20),
            SecondaryButton(
              label: 'Continue with Google',
              icon: Icons.g_mobiledata_rounded,
              onPressed: busy.isBusy ? null : _google,
            ),
            const SizedBox(height: 24),
            Center(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text("Don't have an account? ", style: AppText.muted),
                  GestureDetector(
                    onTap: () => Navigator.pushNamed(context, Routes.signup),
                    child: const Text(
                      'Create Account',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

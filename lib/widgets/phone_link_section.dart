import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../providers/auth_providers.dart';
import '../services/auth_repository.dart';
import 'app_widgets.dart';

/// Self-contained "link a verified mobile number" flow: enter number → receive
/// SMS code → verify. Used by onboarding and Edit Profile.
class PhoneLinkSection extends ConsumerStatefulWidget {
  const PhoneLinkSection({
    super.key,
    this.initialPhone,
    this.onLinked,
    this.onBusyChanged,
  });

  final String? initialPhone;

  /// Called after the number has been verified and linked to the account.
  final ValueChanged<String>? onLinked;
  final ValueChanged<bool>? onBusyChanged;

  @override
  ConsumerState<PhoneLinkSection> createState() => _PhoneLinkSectionState();
}

class _PhoneLinkSectionState extends ConsumerState<PhoneLinkSection> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _phone = TextEditingController(text: widget.initialPhone ?? '');
  final _code = TextEditingController();
  String? _verificationId;
  bool _busy = false;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _setBusy(bool value) {
    setState(() => _busy = value);
    widget.onBusyChanged?.call(value);
  }

  AccountSetupRepository? get _repo {
    final repo = ref.read(authRepositoryProvider);
    return repo is AccountSetupRepository ? repo as AccountSetupRepository : null;
  }

  Future<void> _run(Future<void> Function(AccountSetupRepository repo) body) async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    final repo = _repo;
    if (repo == null) {
      showToast(context, 'Mobile verification is unavailable right now.', error: true);
      return;
    }
    _setBusy(true);
    try {
      await body(repo);
    } on AuthFailure catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } catch (_) {
      if (mounted) showToast(context, 'Could not verify this mobile number. Please try again.', error: true);
    } finally {
      if (mounted) _setBusy(false);
    }
  }

  void _linked() {
    final phone = _phone.text.trim();
    ref.invalidate(authStateProvider);
    if (!mounted) return;
    setState(() => _verificationId = null);
    _code.clear();
    showToast(context, 'Mobile number verified!');
    widget.onLinked?.call(phone);
  }

  Future<void> _sendCode() => _run((repo) async {
        final phone = _phone.text.trim();
        final id = await repo.beginPhoneVerification(phone);
        if (!mounted) return;
        if (id == null) return _linked(); // Instant / auto-retrieved verification.
        setState(() => _verificationId = id);
        showToast(context, 'Verification code sent to $phone');
      });

  Future<void> _verify() => _run((repo) async {
        await repo.confirmPhoneVerification(_verificationId!, _code.text.trim());
        _linked();
      });

  @override
  Widget build(BuildContext context) {
    final codeSent = _verificationId != null;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!codeSent) ...[
            AppTextField(
              label: 'Mobile number',
              hint: '+14155552671',
              controller: _phone,
              keyboardType: TextInputType.phone,
              prefixIcon: Icons.phone_iphone_rounded,
              validator: (v) {
                final phone = v?.trim() ?? '';
                if (phone.isEmpty) return 'Enter a mobile number';
                if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone)) {
                  return 'Use international format, e.g. +14155552671';
                }
                return null;
              },
            ),
            const SizedBox(height: 6),
            const Text('Include your country code. We will text you a 6-digit code.', style: AppText.caption),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Send code',
              icon: Icons.sms_outlined,
              loading: _busy,
              onPressed: _busy ? null : _sendCode,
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
                    onPressed: _busy ? null : () => setState(() => _verificationId = null),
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
              validator: (v) => (v?.trim().length ?? 0) < 6 ? 'Enter the 6-digit code from SMS' : null,
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Verify number',
              loading: _busy,
              onPressed: _busy ? null : _verify,
            ),
          ],
        ],
      ),
    );
  }
}

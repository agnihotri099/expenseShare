import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/currency_provider.dart';
import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';

/// Primary action: royal-blue fill, white label, 12px radius, no shadow.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final bool danger;
  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.loading = false,
    this.icon,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final fill = danger ? AppColors.dangerFill : AppColors.accentFill;
    return Semantics(
      button: true,
      enabled: enabled,
      label: loading ? '$label, loading' : label,
      child: Opacity(
        opacity: onPressed == null ? 0.45 : 1,
        child: Material(
          color: fill,
          borderRadius: BorderRadius.circular(AppRadii.button),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.button),
            onTap: enabled ? onPressed : null,
            child: SizedBox(
              height: 54,
              width: double.infinity,
              child: Center(
                child: loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null) ...[
                            Icon(icon, color: Colors.white, size: 20),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Secondary action: 2px royal outline on transparent.
class SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  const SecondaryButton({super.key, required this.label, this.onPressed, this.icon});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.accent,
          side: BorderSide(color: AppColors.accent, width: 2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.button)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
            Flexible(
              child: Text(label,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Filled field with an always-visible 13px label above (never floating).
class AppTextField extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final bool obscure;
  final TextInputType? keyboardType;
  final IconData? prefixIcon;
  final Widget? suffix;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final int maxLines;
  final bool readOnly;
  final VoidCallback? onTap;

  /// Hard cap on typed/pasted characters (also enforced by security rules for descriptions).
  final int? maxLength;
  const AppTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.obscure = false,
    this.keyboardType,
    this.prefixIcon,
    this.suffix,
    this.validator,
    this.onChanged,
    this.maxLines = 1,
    this.readOnly = false,
    this.onTap,
    this.maxLength,
  });

  OutlineInputBorder _b(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.input),
        borderSide: BorderSide(color: c, width: w),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: Text(label, style: AppText.label)),
        const SizedBox(height: 8),
        Semantics(
          label: label,
          textField: true,
          child: TextFormField(
            controller: controller,
            obscureText: obscure,
            keyboardType: keyboardType,
            validator: validator,
            onChanged: onChanged,
            maxLines: maxLines,
            readOnly: readOnly,
            onTap: onTap,
            inputFormatters: maxLength == null ? null : [LengthLimitingTextInputFormatter(maxLength)],
            autovalidateMode: AutovalidateMode.onUserInteraction,
            style: AppText.body,
            decoration: InputDecoration(
              semanticCounterText: label,
              errorMaxLines: 3,
              // Palette has no red: errors are signalled by a heavy ink border + bold ink text.
              errorStyle: TextStyle(color: AppColors.ink, fontSize: 13, fontWeight: FontWeight.w800),
              hintText: hint,
              hintStyle: AppText.muted.copyWith(color: AppColors.slate),
              filled: true,
              fillColor: AppColors.surface,
              prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, color: AppColors.slate, size: 20),
              suffixIcon: suffix,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              border: _b(AppColors.outline, 1.25),
              enabledBorder: _b(AppColors.outline, 1.25),
              focusedBorder: _b(AppColors.accent, 2),
              errorBorder: _b(AppColors.ink, 2),
              focusedErrorBorder: _b(AppColors.ink, 2),
            ),
          ),
        ),
      ],
    );
  }
}

/// Flat panel: white fill, 1px hairline, 16px radius, no shadow. A [gradient]
/// (legacy API) now means the single inverted "night" band.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Gradient? gradient;
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final inverted = gradient != null;
    final r = BorderRadius.circular(AppRadii.panel);
    return Container(
      decoration: BoxDecoration(
        color: inverted ? AppColors.band : AppColors.surface,
        borderRadius: r,
        border: Border.all(color: inverted ? AppColors.band : AppColors.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Circle with an opaque light-blue fill and ink initials (ink on #96C4E9 ~9:1).
class AppAvatar extends StatelessWidget {
  final String name;
  final double size;
  final Color? color;
  const AppAvatar({super.key, required this.name, this.size = 44, this.color});

  @override
  Widget build(BuildContext context) {
    final initials = name.trim().split(' ').where((p) => p.isNotEmpty).take(2).map((p) => p[0]).join().toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color ?? AppColors.light,
      ),
      child: Text(initials, style: TextStyle(color: AppColors.inkFixed, fontWeight: FontWeight.w800, fontSize: size * 0.36)),
    );
  }
}

/// Outlined label: 6px radius, mist fill, 1px border. Always carries text.
class StatusBadge extends StatelessWidget {
  final String text;
  final Color color;
  const StatusBadge({super.key, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    final c = _textSafe(color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.mist,
        borderRadius: BorderRadius.circular(AppRadii.badge),
        border: Border.all(color: c.withValues(alpha: 0.5)),
      ),
      child: Text(text, style: TextStyle(color: c, fontSize: 13, fontWeight: FontWeight.w700)),
    );
  }
}

/// Positive amount = owed to you (royal blue); negative = you owe (ink).
/// Direction is always stated in words, never by colour alone.
class BalanceText extends ConsumerWidget {
  final double amount;
  final double size;
  /// Currency code to show the amount in (a group's); null = primary currency.
  final String? currency;
  const BalanceText(this.amount, {super.key, this.size = 16, this.currency});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settled = amount == 0;
    final color = settled ? AppColors.slate : (amount > 0 ? AppColors.accent : AppColors.ink);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(settled ? 'settled up' : (amount > 0 ? 'owes you' : 'you owe'),
            style: AppText.caption.copyWith(color: color)),
        if (!settled)
          Text(ref.moneyIn(currency, amount),
              style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: size,
                  fontFeatures: const [FontFeature.tabularFigures()])),
      ],
    );
  }
}

/// Section title with a 2px ink rule above it (the "ledger line").
class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionHeader(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 2, color: AppColors.ink),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: Text(title, style: AppText.h2.copyWith(fontSize: 20, fontWeight: FontWeight.w800))),
              if (action != null)
                TextButton(
                  onPressed: onAction,
                  child: Text(action!, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                )
              else
                const SizedBox(height: 8),
            ],
          ),
        ],
      );
}

/// Choice chip with an explicit per-state label colour (royal+white when
/// selected, white+ink otherwise) so labels can never resolve to invisible.
class AppChoiceChip extends StatelessWidget {
  final Widget label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final Widget? avatar;
  const AppChoiceChip({super.key, required this.label, required this.selected, this.onSelected, this.avatar});

  @override
  Widget build(BuildContext context) => ChoiceChip(
        showCheckmark: false,
        avatar: avatar,
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.accentFill,
        side: BorderSide(color: selected ? (AppColors.dark ? AppColors.light : AppColors.accentFill) : AppColors.outline, width: selected && AppColors.dark ? 2 : 1.25),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.button)),
        label: DefaultTextStyle.merge(
          style: TextStyle(fontWeight: FontWeight.w700, color: selected ? Colors.white : AppColors.ink),
          child: label,
        ),
        selected: selected,
        onSelected: onSelected,
      );
}

/// Ruled row: 64px min height, hairline underneath inset to the text column.
class ListRow extends StatelessWidget {
  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  /// Hairline under the row; turn off for the last row of a bordered panel.
  final bool divider;
  const ListRow({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.divider = true,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: 64),
          padding: EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(border: divider ? Border(bottom: BorderSide(color: AppColors.border)) : null),
          child: Row(
            children: [
              leading,
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.body.copyWith(fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (subtitle != null)
                      Text(subtitle!, style: AppText.muted.copyWith(fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              if (trailing != null) ...[SizedBox(width: 8), trailing!],
            ],
          ),
        ),
      );
}

/// Outlined rounded square (circles are reserved for people/avatars).
class IconTile extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final double size;
  const IconTile(this.icon, {super.key, this.color, this.size = 44});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.panel),
          border: Border.all(color: AppColors.light, width: 1.5),
        ),
        child: Icon(icon, color: color == null || color == AppColors.primary || color == AppColors.cyan ? AppColors.accent : color, size: size * 0.5),
      );
}

/// Empty / error state: ring outline (no filled blob), left-aligned copy.
class StateMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? color;
  StateMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.color,
  });

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left-aligned, ruled: a 4px royal tab over an outlined square glyph.
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadii.panel),
                  border: Border.all(color: AppColors.light, width: 2),
                ),
                child: Icon(icon, size: 30, color: AppColors.accent),
              ),
              const SizedBox(height: 20),
              Text(title, style: AppText.h2),
              const SizedBox(height: 8),
              Text(message, style: AppText.muted),
              if (actionLabel != null) ...[
                const SizedBox(height: 24),
                SizedBox(width: 240, child: SecondaryButton(label: actionLabel!, onPressed: onAction)),
              ],
            ],
          ),
        ),
      );
}

class SkeletonList extends StatefulWidget {
  final int count;
  const SkeletonList({super.key, this.count = 6});

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _bar(double w, double h) => Container(
        width: w,
        height: h,
        decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4)),
      );

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 0.4, end: 1.0).animate(_c),
        child: ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          itemCount: widget.count,
          itemBuilder: (_, _) => Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
            child: Row(
              children: [
                Container(width: 44, height: 44, decoration: BoxDecoration(color: AppColors.border, shape: BoxShape.circle)),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_bar(140, 14), const SizedBox(height: 8), _bar(90, 10)])),
                _bar(52, 16),
              ],
            ),
          ),
        ),
      );
}

/// Handles loading, error (with retry), empty and data states.
class AsyncList<T> extends StatefulWidget {
  final Future<List<T>> Function() load;
  final Widget Function(BuildContext, List<T>) builder;
  final StateMessage emptyState;
  const AsyncList({
    super.key,
    required this.load,
    required this.builder,
    required this.emptyState,
  });

  @override
  State<AsyncList<T>> createState() => _AsyncListState<T>();
}

class _AsyncListState<T> extends State<AsyncList<T>> {
  late Future<List<T>> _future = widget.load();

  void _retry() => setState(() => _future = widget.load());

  @override
  Widget build(BuildContext context) => FutureBuilder<List<T>>(
    future: _future,
    builder: (context, snap) {
      if (snap.connectionState != ConnectionState.done)
        return const SkeletonList();
      if (snap.hasError) {
        return StateMessage(
          icon: Icons.wifi_off_rounded,
          color: AppColors.danger,
          title: 'Something went wrong',
          message:
              'We could not load this. Check your connection and try again.',
          actionLabel: 'Retry',
          onAction: _retry,
        );
      }
      final data = snap.data ?? [];
      if (data.isEmpty) return widget.emptyState;
      return widget.builder(context, data);
    },
  );
}


/// Large left-aligned title under a back/action row, with a 2px ink rule.
class ScreenBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget> actions;
  final bool showBack;
  const ScreenBar(this.title, {super.key, this.actions = const [], this.showBack = true});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 2);

  @override
  Widget build(BuildContext context) => AppBar(
        automaticallyImplyLeading: showBack,
        title: Text(title),
        actions: actions,
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(2),
          child: ColoredBox(color: AppColors.dark ? AppColors.border : AppColors.ink, child: SizedBox(height: 2, width: double.infinity)),
        ),
      );
}

void showToast(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message, style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.dark ? AppColors.ink : Colors.white)),
      backgroundColor: AppColors.dark ? AppColors.tint : (error ? AppColors.night : AppColors.inkFixed),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.input),
        side: error ? const BorderSide(color: AppColors.cyan, width: 2) : BorderSide.none,
      ),
    ));
}

class Validators {
  static String? required(String? v, [String field = 'This field']) =>
      (v == null || v.trim().isEmpty) ? '$field is required' : null;
  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email is required';
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())
        ? null
        : 'Please enter a valid email address.';
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Password is required';
    if (v.length < 8 ||
        !RegExp(r'[A-Z]').hasMatch(v) ||
        !RegExp(r'\d').hasMatch(v)) {
      return 'Password must be at least 8 characters with one uppercase letter and one number.';
    }
    return null;
  }

  /// Largest bill accepted (also enforced by security rules).
  static const maxAmount = 10000000.0;

  static String? amount(String? v) {
    final text = (v ?? '').trim();
    final n = double.tryParse(text);
    if (n == null || !n.isFinite) return 'Enter a valid amount';
    if (n <= 0) return 'Amount must be greater than 0';
    if (n > maxAmount) return 'Amount is too large';
    if (RegExp(r'\.\d{3,}').hasMatch(text))
      return 'Use at most 2 decimal places';
    if ((n * 100).round() == 0) return 'Amount must be at least 0.01';
    return null;
  }
}

/// Maps bright semantic fills to text-safe equivalents (>=4.5:1 on white/tints).
/// Matches by exact constant; alpha variants pass through unchanged, so callers
/// must pass the AppColors constants (or a pre-darkened colour).
Color _textSafe(Color c) {
  if (c == AppColors.success) return AppColors.successText;
  if (c == AppColors.danger) return AppColors.dangerText;
  if (c == AppColors.warning) return AppColors.warningText;
  if (c == AppColors.cyan) return AppColors.primary;
  return c;
}

import 'package:material_ui/material_ui.dart';
import 'theme.dart';

/// Flat royal tile with a split glyph (used on the splash screen).
class BrandMark extends StatelessWidget {
  final double size;
  const BrandMark({super.key, this.size = 56});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.accentFill,
          borderRadius: BorderRadius.circular(size * 0.25),
        ),
        child: Icon(Icons.call_split_rounded, color: Colors.white, size: size * 0.55),
      );
}

/// Auth layout: a night "poster" (wordmark + 4px cyan rule) over a white sheet
/// with a rounded top edge. With [poster] false it is a plain mist page.
class AuthBackdrop extends StatelessWidget {
  final Widget child;
  final bool poster;
  const AuthBackdrop({super.key, required this.child, this.poster = true});

  @override
  Widget build(BuildContext context) {
    if (!poster) {
      return ColoredBox(color: AppColors.bg, child: SafeArea(child: child));
    }
    final mq = MediaQuery.of(context);
    final compact = mq.viewInsets.bottom > 0 || mq.size.height < 640;
    return ColoredBox(
      color: AppColors.night,
      child: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(24, compact ? 12 : 40, 24, compact ? 14 : 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Split.',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 32 : 64,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -2,
                          height: 1)),
                  if (!compact) ...[
                    const SizedBox(height: 8),
                    const Text('Shared expenses, settled.',
                        style: TextStyle(color: AppColors.light, fontSize: 16, fontWeight: FontWeight.w600)),
                  ],
                ],
              ),
            ),
          ),
          Container(height: 4, color: AppColors.cyan),
          Expanded(
            child: Container(
              width: double.infinity,
              color: AppColors.surface,
              child: SafeArea(top: false, child: child),
            ),
          ),
        ],
      ),
    );
  }
}


/// Scrollable, width-constrained body so forms never overflow on small phones.
class FormScroll extends StatelessWidget {
  final List<Widget> children;
  const FormScroll({super.key, required this.children});

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
          ),
        ),
      );
}

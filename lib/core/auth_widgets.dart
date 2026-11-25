import 'package:material_ui/material_ui.dart';
import 'theme.dart';

class BrandMark extends StatelessWidget {
  final double size;
  const BrandMark({super.key, this.size = 56});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: AppGradients.brand,
          borderRadius: BorderRadius.circular(size * 0.3),
          boxShadow: AppShadows.glow,
        ),
        child: Icon(Icons.call_split_rounded, color: Colors.white, size: size * 0.55),
      );
}

/// Soft gradient blobs used behind auth screens.
class AuthBackdrop extends StatelessWidget {
  final Widget child;
  const AuthBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          Positioned(
            top: -140,
            right: -110,
            child: Container(
              width: 340,
              height: 340,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [
                  AppColors.cyan.withValues(alpha: 0.18),
                  AppColors.primary.withValues(alpha: 0.05),
                ]),
              ),
            ),
          ),
          Positioned(
            bottom: -120,
            left: -100,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.light.withValues(alpha: 0.15),
              ),
            ),
          ),
          SafeArea(child: child),
        ],
      );
}

/// Scrollable, width-constrained body so forms never overflow on small phones.
class FormScroll extends StatelessWidget {
  final List<Widget> children;
  const FormScroll({super.key, required this.children});

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
          ),
        ),
      );
}

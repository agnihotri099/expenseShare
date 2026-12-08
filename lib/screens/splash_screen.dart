import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../providers/auth_providers.dart';
import '../core/auth_widgets.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../models/app_user.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();

  @override
  void initState() {
    super.initState();
    _route();
  }

  /// Waits for Firebase to restore the saved session, then routes by auth state.
  Future<void> _route() async {
    AppUser? user;
    try {
      final results = await Future.wait([
        ref.read(authStateProvider.future),
        Future<void>.delayed(const Duration(milliseconds: 1800)),
      ]).timeout(const Duration(seconds: 8));
      user = results.first as AppUser?;
    } catch (_) {
      user = null;
    }
    if (!mounted) return;
    final target = user == null ? Routes.onboarding : Routes.forUser(user);
    Navigator.pushReplacementNamed(context, target);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final anim = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);
    return Scaffold(
      body: AuthBackdrop(
        poster: false,
        child: Center(
          child: FadeTransition(
            opacity: _c,
            child: ScaleTransition(
              scale: Tween(begin: 0.8, end: 1.0).animate(anim),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandMark(size: 96),
                  const SizedBox(height: 24),
                  Text('ExpenseShare', style: AppText.h1),
                  const SizedBox(height: 8),
                  Text('Split smart. Settle simple.', style: AppText.muted),
                  const SizedBox(height: 40),
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.primary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

/// Design tokens from DESIGN.md (Anuyog system).
class AppColors {
  static const primary = Color(0xFF3266B2);
  static const accent = Color(0xFF3158A8);
  static const cyan = Color(0xFF36C5F3);
  static const light = Color(0xFF96C4E9);
  static const ink = Color(0xFF142235);
  static const slate = Color(0xFF526477);
  static const mist = Color(0xFFF3F7FB);
  static const bg = Color(0xFFFAFCFE);
  static const border = Color(0xFFDCE6EF);
  static const success = Color(0xFF10B981);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);
}

class AppGradients {
  static const brand = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.cyan, AppColors.primary],
  );
  static const deep = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.primary, AppColors.accent],
  );
}

class AppShadows {
  static final soft = [
    BoxShadow(
      color: AppColors.ink.withValues(alpha: 0.05),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];
  static final glow = [
    BoxShadow(
      color: AppColors.primary.withValues(alpha: 0.25),
      blurRadius: 24,
      offset: const Offset(0, 10),
    ),
  ];
}

class AppText {
  static const _f = 'Manrope';
  static const h1 = TextStyle(fontFamily: _f, fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.2);
  static const h2 = TextStyle(fontFamily: _f, fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.ink);
  static const title = TextStyle(fontFamily: _f, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink);
  static const body = TextStyle(fontFamily: _f, fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.ink);
  static const muted = TextStyle(fontFamily: _f, fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.slate);
  static const caption = TextStyle(fontFamily: _f, fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.slate);
  static const label = TextStyle(fontFamily: _f, fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.ink);
}

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Manrope',
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      secondary: AppColors.cyan,
      error: AppColors.danger,
      surface: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      foregroundColor: AppColors.ink,
      titleTextStyle: AppText.title,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

String money(double v, {String symbol = '\$'}) =>
    '$symbol${v.abs().toStringAsFixed(2).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+\.)'), (m) => '${m[1]},')}';

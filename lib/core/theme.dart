import 'package:material_ui/material_ui.dart';

/// "Ledger Line" design tokens. Palette is exactly DESIGN.md's (Anuyog system).
///
/// Surface/text colours are theme-aware getters: [dark] is set once at the app
/// root (see ExpenseShareApp) from the Light/Dark/System preference, and the
/// whole tree rebuilds when it flips. Brand colours that never change stay const.
class AppColors {
  /// True while the dark theme is active. Set only by the app root.
  static bool dark = false;

  // ── Brand (constant in both themes) ───────────────────────────────────────
  static const primaryFill = Color(0xFF3266B2); // deep blue (fills only)
  static const accentFill = Color(0xFF3158A8); // royal blue: button/bar FILLS (white text on it = 6.8:1)
  static const cyan = Color(0xFF36C5F3); // accent only: bars/rules, never text or text background
  static const light = Color(0xFF96C4E9); // decorative fills + text on night
  static const mid = Color(0xFF438BCB);
  static const night = Color(0xFF101820);
  /// Ink for text that sits on a fixed LIGHT fill (e.g. avatar initials on #96C4E9).
  static const inkFixed = Color(0xFF142235);
  static const dangerFill = Color(0xFFB42318); // destructive fill, white text 6.5:1
  static const success = Color(0xFF10B981);
  static const warning = Color(0xFFF59E0B);

  // ── Theme-aware ───────────────────────────────────────────────────────────
  /// Deep blue on light; light blue on night, for text/icons/indicators (>= 5.5:1 on their page).
  static Color get primary => dark ? light : primaryFill;
  /// Outline for unselected controls/fields: slate on light, a brighter steel on night (>= 3:1 + still quiet).
  static Color get outline => dark ? const Color(0xFF6F85A0) : const Color(0xFF526477);
  /// Royal blue on light; light blue on night (both >= 6.7:1 against their page).
  static Color get accent => dark ? light : accentFill;
  static Color get ink => dark ? const Color(0xFFF3F7FB) : inkFixed;
  static Color get slate => dark ? const Color(0xFFA8B8C8) : const Color(0xFF526477);
  static Color get bg => dark ? night : const Color(0xFFF3F7FB);
  static Color get mist => dark ? const Color(0xFF1B2938) : const Color(0xFFF3F7FB);
  static Color get surface => dark ? const Color(0xFF1B2938) : const Color(0xFFFFFFFF);
  static Color get border => dark ? const Color(0xFF3A506B) : const Color(0xFFDCE6EF);
  static Color get tint => dark ? const Color(0xFF1F3550) : const Color(0xFFDAEAF7);
  static Color get tintSoft => dark ? const Color(0xFF192A40) : const Color(0xFFEAF3FB);
  /// The single inverted band: night on light; a lifted steel-blue on dark (night would vanish,
  /// and royal is reserved for buttons). White on it is ~11:1, light blue ~6:1.
  static Color get band => dark ? const Color(0xFF223B5C) : night;
  static Color get bandSub => light;
  /// Destructive text/icons (>= 4.5:1 on the page in both themes).
  static Color get danger => dark ? const Color(0xFFF97066) : dangerFill;
  static Color get successText => accent; // "owed to you"
  static Color get dangerText => ink; // "you owe" (direction is also stated in words)
  static Color get warningText => dark ? const Color(0xFFFBBF24) : const Color(0xFF92400E);
}

class AppRadii {
  static const double input = 8;
  static const double button = 8;
  static const double panel = 8;
  static const double sheet = 16;
  static const double badge = 6;
}

/// Flat gradients kept for API compatibility: the new system uses solid bands.
class AppGradients {
  static const brand = LinearGradient(colors: [AppColors.accentFill, AppColors.accentFill]);
  static const deep = LinearGradient(colors: [AppColors.accentFill, AppColors.accentFill]);
  static const night = LinearGradient(colors: [AppColors.night, AppColors.night]);
}

/// Zero shadows: depth comes from hairlines and rules, never elevation.
class AppShadows {
  static const List<BoxShadow> soft = [];
  static const List<BoxShadow> glow = [];
}

class AppText {
  static const _f = 'Manrope';
  static TextStyle get display => TextStyle(
      fontFamily: _f,
      fontSize: 48,
      fontWeight: FontWeight.w800,
      color: AppColors.ink,
      letterSpacing: -1.5,
      height: 1.05,
      fontFeatures: const [FontFeature.tabularFigures()]);
  static TextStyle get h1 => TextStyle(fontFamily: _f, fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.15, letterSpacing: -0.6);
  static TextStyle get h2 => TextStyle(fontFamily: _f, fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.ink, letterSpacing: -0.3);
  static TextStyle get title => TextStyle(fontFamily: _f, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink);
  static TextStyle get body => TextStyle(fontFamily: _f, fontSize: 16, fontWeight: FontWeight.w500, color: AppColors.ink, height: 1.4);
  static TextStyle get muted => TextStyle(fontFamily: _f, fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.slate, height: 1.4);
  static TextStyle get caption => TextStyle(fontFamily: _f, fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.slate);
  static TextStyle get label => TextStyle(fontFamily: _f, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink, letterSpacing: 0.2);
  static TextStyle get overline => TextStyle(fontFamily: _f, fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink, letterSpacing: 0.8);
}

/// Builds the light or dark ThemeData. Call after setting [AppColors.dark]
/// (the app root does this) so every getter resolves for the same brightness.
ThemeData buildTheme({bool dark = false}) {
  AppColors.dark = dark;
  final inputRadius = BorderRadius.circular(AppRadii.input);
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primaryFill,
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: AppColors.accent,
    onPrimary: dark ? AppColors.night : Colors.white,
    secondary: AppColors.cyan,
    error: AppColors.ink,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
  ).copyWith(
    secondaryContainer: AppColors.tint,
    onSecondaryContainer: AppColors.accent,
    primaryContainer: AppColors.tint,
    onPrimaryContainer: AppColors.accent,
    outline: AppColors.slate,
    outlineVariant: AppColors.border,
    surfaceContainerHighest: AppColors.tint,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: dark ? Brightness.dark : Brightness.light,
    fontFamily: 'Manrope',
    scaffoldBackgroundColor: AppColors.bg,
    splashFactory: InkRipple.splashFactory,
    colorScheme: scheme,
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.accentFill,
      foregroundColor: Colors.white,
      elevation: 0,
      focusElevation: 0,
      highlightElevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.button)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.slate),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.accentFill : AppColors.surface),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? (dark ? AppColors.light : AppColors.accentFill) : AppColors.outline),
      trackOutlineWidth: const WidgetStatePropertyAll(2),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        selectedBackgroundColor: AppColors.accentFill,
        selectedForegroundColor: Colors.white,
        side: BorderSide(color: AppColors.outline, width: 1.25),
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.button)),
        textStyle: const TextStyle(fontFamily: 'Manrope', fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.button)),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      foregroundColor: AppColors.ink,
      titleTextStyle: AppText.h2,
    ),
    dividerTheme: DividerThemeData(color: AppColors.border, thickness: 1, space: 1),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.panel),
        side: BorderSide(color: AppColors.ink, width: 2),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadii.sheet)),
        side: BorderSide(color: AppColors.ink, width: 2),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.accentFill,
      checkmarkColor: Colors.white,
      labelStyle: WidgetStateTextStyle.resolveWith((s) => TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w700,
            color: s.contains(WidgetState.selected) ? Colors.white : AppColors.ink,
          )),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.button)),
      side: BorderSide(color: AppColors.outline, width: 1.25),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.accent, shape: RoundedRectangleBorder(borderRadius: inputRadius)),
    ),
    inputDecorationTheme: InputDecorationTheme(border: OutlineInputBorder(borderRadius: inputRadius)),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? AppColors.tint : AppColors.inkFixed,
      contentTextStyle: TextStyle(fontFamily: 'Manrope', fontWeight: FontWeight.w700, color: dark ? AppColors.ink : Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.input)),
    ),
  );
}

String money(double v, {String symbol = '\$'}) =>
    '$symbol${v.abs().toStringAsFixed(2).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+\.)'), (m) => '${m[1]},')}';

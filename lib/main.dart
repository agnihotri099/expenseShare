import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'core/routes.dart';
import 'core/theme.dart';
import 'firebase_options.dart';
import 'models/app_user.dart';
import 'providers/auth_providers.dart';
import 'providers/theme_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final languageCode = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  if (languageCode.isNotEmpty && languageCode != 'und') {
    await FirebaseAuth.instance.setLanguageCode(languageCode);
  }
  runApp(const ProviderScope(child: ExpenseShareApp()));
}

final navigatorKey = GlobalKey<NavigatorState>();

class ExpenseShareApp extends ConsumerStatefulWidget {
  const ExpenseShareApp({super.key});

  @override
  ConsumerState<ExpenseShareApp> createState() => _ExpenseShareAppState();
}

class _ExpenseShareAppState extends ConsumerState<ExpenseShareApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// "System" follows the OS live: rebuild when the device flips light/dark.
  @override
  void didChangePlatformBrightness() => setState(() {});

  @override
  Widget build(BuildContext context) {
    // If the session ends while the app is open (token revoked, account disabled, sign-out), return to login.
    ref.listen<AsyncValue<AppUser?>>(authStateProvider, (prev, next) {
      final wasSignedIn = prev?.value != null;
      if (wasSignedIn && next.hasValue && next.value == null) {
        navigatorKey.currentState?.pushNamedAndRemoveUntil(Routes.login, (_) => false);
      }
    });

    // One resolved ThemeData: AppColors getters read a single global brightness,
    // so the app builds exactly one theme for the active mode.
    final mode = ref.watch(themeModeProvider);
    final platformDark = WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
    final dark = mode == ThemeMode.dark || (mode == ThemeMode.system && platformDark);

    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'ExpenseShare',
      theme: buildTheme(dark: dark),
      initialRoute: Routes.splash,
      routes: Routes.table,
    );
  }
}

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'core/routes.dart';
import 'core/theme.dart';
import 'firebase_options.dart';
import 'models/app_user.dart';
import 'providers/auth_providers.dart';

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

class ExpenseShareApp extends ConsumerWidget {
  const ExpenseShareApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // If the session ends while the app is open (token revoked, account disabled, sign-out), return to login.
    ref.listen<AsyncValue<AppUser?>>(authStateProvider, (prev, next) {
      final wasSignedIn = prev?.value != null;
      if (wasSignedIn && next.hasValue && next.value == null) {
        navigatorKey.currentState?.pushNamedAndRemoveUntil(Routes.login, (_) => false);
      }
    });

    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'ExpenseShare',
      theme: buildTheme(),
      initialRoute: Routes.splash,
      routes: Routes.table,
    );
  }
}

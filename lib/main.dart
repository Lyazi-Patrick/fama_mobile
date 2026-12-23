import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'core/navigation/app_navigator.dart';
import 'core/theme/app_settings_provider.dart';
import 'core/theme/fama_theme.dart';
import 'features/auth/auth_provider.dart';
import 'features/auth/landing_screen.dart';
import 'features/home/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  runApp(const FamaApp());
}

class FamaApp extends StatelessWidget {
  const FamaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..bootstrap()),
        ChangeNotifierProvider(create: (_) => AppSettingsProvider()..load()),
      ],
      child: Consumer<AppSettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: 'FAMA',
            debugShowCheckedModeBanner: false,
            theme: FamaTheme.light,
            darkTheme: FamaTheme.dark,
            themeMode: settings.themeMode,
            navigatorKey: appNavigatorKey,
            home: const AuthGate(),
          );
        },
      ),
    );
  }
}

/// Routes to the login screen or the main app shell based on auth status.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    switch (auth.status) {
      case AuthStatus.unknown:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case AuthStatus.authenticated:
        return const HomeShell();
      case AuthStatus.unauthenticated:
        return const LandingScreen();
    }
  }
}

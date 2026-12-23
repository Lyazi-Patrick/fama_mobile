import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fama_mobile/core/l10n/app_strings.dart';
import 'package:fama_mobile/core/theme/app_settings_provider.dart';
import 'package:fama_mobile/core/theme/fama_theme.dart';
import 'package:fama_mobile/features/auth/landing_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:8000/api');

    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      return null;
    });
  });

  testWidgets('LandingScreen renders FAMA hero and switches languages', (WidgetTester tester) async {
    final settings = AppSettingsProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<AppSettingsProvider>.value(
        value: settings,
        child: MaterialApp(
          theme: FamaTheme.light,
          home: const LandingScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('FAMA'), findsOneWidget);
    expect(find.text('Register as a Farmer'), findsOneWidget);
    expect(find.text('Already a Member? Log In'), findsOneWidget);

    await settings.setLanguage('lg');
    await tester.pump();

    expect(find.text(AppStrings.of('lg', 'Register as a Farmer')), findsOneWidget);
  });
}

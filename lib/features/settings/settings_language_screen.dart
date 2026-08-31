import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_settings_provider.dart';

/// Persists a language choice, but doesn't yet translate any screen --
/// the app has no localization (l10n) scaffolding at all today (no
/// flutter_localizations, no ARB files, no AppLocalizations usage
/// anywhere). Wiring real translations through every screen is a
/// substantial separate task. This screen exists so the preference exists
/// and is remembered, ready for that work to plug into later.
class SettingsLanguageScreen extends StatelessWidget {
  const SettingsLanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Language')),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Only English is fully translated today. Your choice is saved '
              'and will take effect automatically once other languages are added.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          ...kSupportedLanguages.map((lang) => RadioListTile<String>(
                title: Text(lang.label),
                value: lang.code,
                groupValue: settings.languageCode,
                onChanged: (code) {
                  if (code != null) context.read<AppSettingsProvider>().setLanguage(code);
                },
              )),
        ],
      ),
    );
  }
}

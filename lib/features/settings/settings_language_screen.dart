import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_settings_provider.dart';

class SettingsLanguageScreen extends StatelessWidget {
  const SettingsLanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.tr(context, 'Language'))),
      body: RadioGroup<String>(
        groupValue: settings.languageCode,
        onChanged: (code) {
          if (code != null) context.read<AppSettingsProvider>().setLanguage(code);
        },
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Choose your preferred language for navigation labels and Ask FAMA AI responses.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            ...kSupportedLanguages.map(
              (lang) => RadioListTile<String>(
                title: Text('${lang.flag}  ${lang.label}'),
                value: lang.code,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

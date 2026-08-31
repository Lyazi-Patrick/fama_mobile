import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_settings_provider.dart';

class SettingsThemeScreen extends StatelessWidget {
  const SettingsThemeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Dark mode')),
      body: SwitchListTile(
        title: const Text('Dark mode'),
        subtitle: const Text('Use a dark color scheme throughout the app.'),
        value: settings.isDarkMode,
        onChanged: (value) => context.read<AppSettingsProvider>().setDarkMode(value),
      ),
    );
  }
}

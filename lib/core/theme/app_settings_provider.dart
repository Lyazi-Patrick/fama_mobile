import 'package:flutter/material.dart';
import '../storage/app_preferences.dart';

/// Supported display languages. Only 'en' has real translated strings
/// today -- see the note on SettingsLanguageScreen. The others are wired
/// up end-to-end (persisted, sent nowhere sensitive) so the UI and choice
/// exist now, with actual translation as a separate follow-up.
class AppLanguage {
  final String code;
  final String label;
  const AppLanguage(this.code, this.label);
}

const kSupportedLanguages = [
  AppLanguage('en', 'English'),
  AppLanguage('lg', 'Luganda'),
  AppLanguage('sw', 'Kiswahili'),
];

class AppSettingsProvider extends ChangeNotifier {
  final _prefs = AppPreferences();

  ThemeMode themeMode = ThemeMode.light;
  String languageCode = 'en';
  bool _loaded = false;

  bool get isDarkMode => themeMode == ThemeMode.dark;

  Future<void> load() async {
    if (_loaded) return;
    themeMode = (await _prefs.readDarkMode()) ? ThemeMode.dark : ThemeMode.light;
    languageCode = await _prefs.readLanguage();
    _loaded = true;
    notifyListeners();
  }

  Future<void> setDarkMode(bool enabled) async {
    themeMode = enabled ? ThemeMode.dark : ThemeMode.light;
    await _prefs.saveDarkMode(enabled);
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    languageCode = code;
    await _prefs.saveLanguage(code);
    notifyListeners();
  }
}

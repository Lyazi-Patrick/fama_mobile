import 'package:flutter/material.dart';
import '../network/api_client.dart';
import '../storage/app_preferences.dart';

class AppLanguage {
  final String code;
  final String label;
  final String flag;
  const AppLanguage(this.code, this.label, this.flag);
}

const kSupportedLanguages = [
  AppLanguage('en', 'English', '🇬🇧'),
  AppLanguage('lg', 'Luganda', '🇺🇬'),
  AppLanguage('sw', 'Kiswahili', '🇹🇿'),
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
    ApiClient.instance.locale = languageCode;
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
    ApiClient.instance.locale = code;
    await _prefs.saveLanguage(code);
    notifyListeners();
  }
}

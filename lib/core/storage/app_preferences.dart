import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Local-only settings that should persist across app restarts without a
/// server round trip -- dark mode and language are read on every app
/// launch, before there's even necessarily a logged-in user yet.
/// Kept separate from SecureStorage (auth token only) and from server-side
/// preferences (push_enabled, which AccountApiService is the source of
/// truth for -- this only caches it for instant display).
class AppPreferences {
  static const _darkModeKey = 'fama_dark_mode';
  static const _languageKey = 'fama_language';
  final _storage = const FlutterSecureStorage();

  Future<bool> readDarkMode() async {
    final value = await _storage.read(key: _darkModeKey);
    return value == 'true';
  }

  Future<void> saveDarkMode(bool enabled) => _storage.write(key: _darkModeKey, value: enabled.toString());

  /// ISO language code, e.g. 'en', 'lg' (Luganda), 'sw' (Swahili).
  Future<String> readLanguage() async {
    return await _storage.read(key: _languageKey) ?? 'en';
  }

  Future<void> saveLanguage(String code) => _storage.write(key: _languageKey, value: code);
}

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:url_launcher/url_launcher.dart';

/// Builds links into the Laravel website from the mobile app.
///
/// Admin tools intentionally stay on the website, so the mobile bottom nav
/// can mirror the sidebar labels/order while opening the real desktop pages
/// rather than duplicating a large admin surface inside Flutter.
class FamaWeb {
  const FamaWeb._();

  static String get baseUrl {
    final configured = dotenv.env['WEB_BASE_URL']?.trim();
    if (configured != null && configured.isNotEmpty) {
      return _trimTrailingSlash(configured);
    }

    final api = dotenv.env['API_BASE_URL'] ?? 'http://127.0.0.1:8000/api';
    return _trimTrailingSlash(api.replaceFirst(RegExp(r'/api/?$'), ''));
  }

  static Uri uri(String path) {
    final cleanPath = path.replaceFirst(RegExp(r'^/'), '');
    return Uri.parse('$baseUrl/$cleanPath');
  }

  static Future<bool> open(String path) {
    return launchUrl(uri(path), mode: LaunchMode.externalApplication);
  }

  static String _trimTrailingSlash(String value) {
    var result = value.trim();
    while (result.endsWith('/')) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }
}

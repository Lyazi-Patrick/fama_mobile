import 'package:flutter/services.dart';

/// Reports whether the native build has a real Google Maps API key.
///
/// The outlet form falls back to GPS/manual coordinates when this is false so
/// a missing key can never crash the app when the map picker opens.
class MapConfigService {
  static const MethodChannel _channel = MethodChannel('com.fama/map_config');
  static bool? _cached;

  static Future<bool> hasEmbeddedMaps() async {
    final cached = _cached;
    if (cached != null) return cached;

    try {
      final configured =
          await _channel.invokeMethod<bool>('hasGoogleMapsKey') ?? false;
      _cached = configured;
      return configured;
    } on MissingPluginException {
      _cached = false;
      return false;
    } catch (_) {
      _cached = false;
      return false;
    }
  }
}

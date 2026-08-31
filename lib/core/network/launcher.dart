import 'package:url_launcher/url_launcher.dart';

/// decision: farmers no longer contact outlets or extension workers
/// directly (service requests and outlet interest both now route through
/// FAMA's admin instead, to protect retention). Directions to a public
/// business location isn't the same kind of direct-contact channel, so
/// that one stays.
Future<bool> launchDirections(double latitude, double longitude) async {
  final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$latitude,$longitude');
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

import '../core/utils/parsing.dart';

class AppUser {
  final int id;
  final String name;
  final String email;
  final String? phone;
  final double? latitude;
  final double? longitude;
  final String? extensionService;
  final String? district;
  final String? subcounty;
  final String? village;
  final bool hasUsablePassword;
  final List<String> roles;

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.latitude,
    this.longitude,
    this.extensionService,
    this.district,
    this.subcounty,
    this.village,
    this.hasUsablePassword = true,
    this.roles = const [],
  });

  bool get isDealer => roles.contains('input_dealer');
  bool get isExtensionWorker => roles.contains('extension_worker');
  bool get isFarmer => roles.contains('farmer') || roles.isEmpty;
  bool get isAdmin => roles.contains('admin');

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: asInt(json['id']),
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'],
      latitude: asDoubleOrNull(json['latitude']),
      longitude: asDoubleOrNull(json['longitude']),
      extensionService: json['extension_service'],
      district: json['district'],
      subcounty: json['subcounty'],
      village: json['village'],
      hasUsablePassword: json['has_usable_password'] ?? true,
      roles: (json['roles'] as List<dynamic>? ?? [])
          .map((r) => r['name'].toString())
          .toList(),
    );
  }
}

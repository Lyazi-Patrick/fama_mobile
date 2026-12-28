import '../core/utils/parsing.dart';

class ProviderItem {
  final int id;
  final int userId;
  final String name;
  final String? bio;
  final String? briefProfile;
  final String? whatsappNumber;
  final String? extensionService;
  final String? extensionServiceSlug;
  final List<String> serviceNames;
  final List<String> serviceSlugs;
  final String? specialization;
  final String? district;
  final String? serviceArea;
  final List<String> serviceAreas;
  final String? imagePath;
  final double? latitude;
  final double? longitude;
  final List<String> tags;
  final List<ProviderServiceItem> services;
  final int serviceCount;
  final String? pricingLabel;
  final String? availabilityLabel;
  final String status;

  ProviderItem({
    required this.id,
    required this.userId,
    required this.name,
    this.bio,
    this.briefProfile,
    this.whatsappNumber,
    this.extensionService,
    this.extensionServiceSlug,
    this.serviceNames = const [],
    this.serviceSlugs = const [],
    this.specialization,
    this.district,
    this.serviceArea,
    this.serviceAreas = const [],
    this.imagePath,
    this.latitude,
    this.longitude,
    this.tags = const [],
    this.services = const [],
    this.serviceCount = 0,
    this.pricingLabel,
    this.availabilityLabel,
    required this.status,
  });

  factory ProviderItem.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    final rawTags = (json['tags'] as List<dynamic>? ?? []);
    final rawServices = (json['services'] as List<dynamic>? ?? []);

    return ProviderItem(
      id: asInt(json['id'] ?? user?['id']),
      userId: asInt(json['user_id'] ?? user?['id']),
      name: user?['name'] ?? json['name'] ?? 'Unknown provider',
      bio: json['bio'],
      briefProfile: json['brief_profile'],
      whatsappNumber: json['whatsapp_number'],
      extensionService: json['extension_service'] ?? user?['extension_service'],
      extensionServiceSlug:
          json['extension_service_slug'] ?? user?['extension_service_slug'],
      serviceNames: (json['service_names'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      serviceSlugs: (json['service_slugs'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      specialization: json['specialization'] ?? user?['specialization'],
      district: user?['district'] ?? json['district'],
      serviceArea: json['service_area'],
      serviceAreas: (json['service_areas'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      imagePath: json['image_path'],
      latitude: asDoubleOrNull(user?['latitude'] ?? json['latitude']),
      longitude: asDoubleOrNull(user?['longitude'] ?? json['longitude']),
      tags: rawTags
          .map((t) => t is Map<String, dynamic>
              ? t['name'].toString()
              : t.toString())
          .where((t) => t.isNotEmpty)
          .toList(),
      services: rawServices
          .whereType<Map<String, dynamic>>()
          .map(ProviderServiceItem.fromJson)
          .toList(),
      serviceCount: asInt(json['service_count'] ?? rawServices.length),
      pricingLabel: json['pricing_label'],
      availabilityLabel: json['availability_label'],
      status: json['status'] ?? 'pending',
    );
  }
}

class ProviderServiceItem {
  final int id;
  final String name;
  final String? slug;
  final String? serviceArea;
  final String? pricingLabel;
  final String? availabilityLabel;
  final List<String> tags;

  const ProviderServiceItem({
    required this.id,
    required this.name,
    this.slug,
    this.serviceArea,
    this.pricingLabel,
    this.availabilityLabel,
    this.tags = const [],
  });

  factory ProviderServiceItem.fromJson(Map<String, dynamic> json) {
    return ProviderServiceItem(
      id: asInt(json['id']),
      name: json['name'].toString(),
      slug: json['slug']?.toString(),
      serviceArea: json['service_area']?.toString(),
      pricingLabel: json['pricing_label']?.toString(),
      availabilityLabel: json['availability_label']?.toString(),
      tags: (json['tags'] as List<dynamic>? ?? [])
          .map((t) => t.toString())
          .toList(),
    );
  }
}

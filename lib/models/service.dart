import '../core/utils/parsing.dart';

class ServiceItem {
  final int id;
  final int userId;
  final int? extensionServiceId;
  final String name;
  final String? description;
  final String? serviceArea;
  final int? coverageRadiusKm;
  final String? pricingModel;
  final String? availability;
  final String? imagePath;
  final String status;
  final String? adminComments;
  final DateTime? createdAt;
  final List<String> tags;
  final List<int> tagIds;

  ServiceItem({
    required this.id,
    required this.userId,
    this.extensionServiceId,
    required this.name,
    this.description,
    this.serviceArea,
    this.coverageRadiusKm,
    this.pricingModel,
    this.availability,
    this.imagePath,
    required this.status,
    this.adminComments,
    this.createdAt,
    this.tags = const [],
    this.tagIds = const [],
  });

  factory ServiceItem.fromJson(Map<String, dynamic> json) {
    final rawTags = (json['tags'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();
    return ServiceItem(
      id: asInt(json['id']),
      userId: asInt(json['user_id']),
      extensionServiceId: json['extension_service_id'] != null
          ? asInt(json['extension_service_id'])
          : null,
      name: json['name'] ?? '',
      description: json['description'],
      serviceArea: json['service_area']?.toString(),
      coverageRadiusKm: json['coverage_radius_km'] != null
          ? asInt(json['coverage_radius_km'])
          : null,
      pricingModel: json['pricing_model']?.toString(),
      availability: json['availability']?.toString(),
      imagePath: json['image_path'],
      status: json['status'] ?? 'pending',
      adminComments: json['admin_comments']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      tags: rawTags.map((t) => t['name'].toString()).toList(),
      tagIds: rawTags.map((t) => asInt(t['id'])).toList(),
    );
  }

  String? get serviceAreaLabel {
    if (serviceArea == null || serviceArea!.trim().isEmpty) return null;
    return coverageRadiusKm != null
        ? '$serviceArea (+$coverageRadiusKm km)'
        : serviceArea;
  }

  String get statusLabel {
    switch (status) {
      case 'approved':
        return 'Approved & Active';
      case 'pending':
        return 'Pending Review';
      default:
        return status.isEmpty
            ? 'Rejected'
            : status[0].toUpperCase() + status.substring(1);
    }
  }
}

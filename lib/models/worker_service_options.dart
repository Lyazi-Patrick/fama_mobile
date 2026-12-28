import '../core/utils/parsing.dart';
import 'tag.dart';

class CatalogServiceOption {
  final int id;
  final String name;
  final String slug;
  final List<Tag> specializations;

  CatalogServiceOption({
    required this.id,
    required this.name,
    required this.slug,
    required this.specializations,
  });

  factory CatalogServiceOption.fromJson(Map<String, dynamic> json) =>
      CatalogServiceOption(
        id: asInt(json['id']),
        name: json['name']?.toString() ?? '',
        slug: json['slug']?.toString() ?? '',
        specializations: (json['specializations'] as List<dynamic>? ?? [])
            .map((e) => Tag.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class OptionValue {
  final String value;
  final String label;

  const OptionValue({required this.value, required this.label});

  factory OptionValue.fromJson(Map<String, dynamic> json) => OptionValue(
        value: json['value']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
      );
}

/// Canonical options returned by GET /api/worker-service-options.
/// Mirrors Laravel's WorkerServiceCatalog and config/fama.php.
class WorkerServiceOptions {
  final List<CatalogServiceOption> services;
  final List<String> districts;
  final Map<String, List<String>> districtGroups;
  final String nationwide;
  final List<int> coverageRadiiKm;
  final List<OptionValue> pricingModels;
  final List<OptionValue> availabilityOptions;

  WorkerServiceOptions({
    required this.services,
    required this.districts,
    required this.districtGroups,
    required this.nationwide,
    required this.coverageRadiiKm,
    required this.pricingModels,
    required this.availabilityOptions,
  });

  factory WorkerServiceOptions.fromJson(Map<String, dynamic> json) {
    final rawGroups = json['district_groups'] as Map<String, dynamic>? ?? {};
    final districtGroups = rawGroups.map(
      (region, names) => MapEntry(
        region,
        (names as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      ),
    );
    return WorkerServiceOptions(
      services: (json['services'] as List<dynamic>? ?? [])
          .map((e) => CatalogServiceOption.fromJson(
              Map<String, dynamic>.from(e as Map)))
          .toList(),
      districts: (json['districts'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      districtGroups: districtGroups,
      nationwide: json['nationwide']?.toString() ?? 'Nationwide',
      coverageRadiiKm: (json['coverage_radii_km'] as List<dynamic>? ?? [])
          .map((e) => asInt(e))
          .toList(),
      pricingModels: (json['pricing_models'] as List<dynamic>? ?? [])
          .map((e) => OptionValue.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      availabilityOptions: (json['availability_options'] as List<dynamic>? ??
              [])
          .map((e) => OptionValue.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  /// Region a district belongs to, if provided by the catalog.
  String? regionFor(String district) {
    for (final entry in districtGroups.entries) {
      if (entry.value.contains(district)) return entry.key;
    }
    return null;
  }

  String? pricingLabel(String? value) => pricingModels
      .cast<OptionValue?>()
      .firstWhere((e) => e?.value == value, orElse: () => null)
      ?.label;

  String? availabilityLabel(String? value) => availabilityOptions
      .cast<OptionValue?>()
      .firstWhere((e) => e?.value == value, orElse: () => null)
      ?.label;
}

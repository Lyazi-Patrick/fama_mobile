import 'package:flutter/material.dart';

/// Grouped agricultural-input categories used by both the web Find Market
/// form and the mobile listing/filter screens. These are the eight grouped
/// versions of the eleven dealer category suggestions — related items are
/// combined so sellers do not have to guess where a product belongs.
class InputCategory {
  const InputCategory(this.value, this.label, this.icon, this.subcategories);

  final String value;
  final String label;
  final IconData icon;
  final List<String> subcategories;
}

const List<InputCategory> inputCategories = [
  InputCategory('seeds_planting', 'Seeds & Planting Material', Icons.grass_outlined, [
    'Certified Seeds & Planting Material',
  ]),
  InputCategory('soil_crop_nutrition', 'Soil & Crop Nutrition', Icons.compost_outlined, [
    'Organic & Bio Inputs',
    'Fertilizers & Soil Amendments',
  ]),
  InputCategory('crop_protection', 'Crop Protection', Icons.science_outlined, [
    'Crop Protection Products',
  ]),
  InputCategory('tools_machinery', 'Tools & Machinery', Icons.build_outlined, [
    'Farm Tools & Hand Equipment',
    'Farm Machinery & Spare Parts',
  ]),
  InputCategory('animal_feed_health', 'Animal Feed & Health', Icons.pets_outlined, [
    'Animal Feed & Supplements',
    'Animal Health Supplies',
  ]),
  InputCategory('irrigation_water', 'Irrigation & Water Management', Icons.water_drop_outlined, [
    'Irrigation & Water Management',
  ]),
  InputCategory('post_harvest_storage', 'Post-Harvest & Storage', Icons.inventory_2_outlined, [
    'Post-Harvest & Storage',
  ]),
  InputCategory('greenhouse_protected', 'Greenhouse & Protected Farming', Icons.thermostat_outlined, [
    'Greenhouse & Protected Farming',
  ]),
];

String? inputCategoryLabel(String? value) {
  if (value == null || value.isEmpty) return null;
  for (final category in inputCategories) {
    if (category.value == value) return category.label;
  }
  return value;
}

import 'dart:io';
import 'package:dio/dio.dart';
import '../core/network/api_client.dart';
import '../models/service.dart';
import '../models/worker_service_options.dart';

class ServiceApiService {
  final _dio = ApiClient.instance.dio;

  /// GET /api/worker-service-options -- canonical service names and structured
  /// fields shared with the website's WorkerServiceCatalog.
  Future<WorkerServiceOptions> fetchWorkerServiceOptions() async {
    final response = await _dio.get('/worker-service-options');
    return WorkerServiceOptions.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<List<ServiceItem>> fetchServices({String? search}) async {
    final response = await _dio.get('/services', queryParameters: {
      if (search != null && search.isNotEmpty) 'search': search,
    });
    final items = response.data['data'] as List<dynamic>;
    return items
        .map((e) => ServiceItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// GET /api/my-services -- all of the caller's own services, any status.
  Future<List<ServiceItem>> fetchMyServices() async {
    final response = await _dio.get('/my-services');
    final items = response.data as List<dynamic>;
    return items
        .map((e) => ServiceItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<ServiceItem> createService({
    required int extensionServiceId,
    required List<int> tagIds,
    required String serviceArea,
    int? coverageRadiusKm,
    required String pricingModel,
    required String availability,
    File? image,
  }) async {
    final formData = FormData.fromMap({
      'extension_service_id': extensionServiceId,
      'tags[]': tagIds,
      'service_area': serviceArea,
      if (coverageRadiusKm != null) 'coverage_radius_km': coverageRadiusKm,
      'pricing_model': pricingModel,
      'availability': availability,
      if (image != null) 'image': await MultipartFile.fromFile(image.path),
    });
    final response = await _dio.post('/services', data: formData);
    return ServiceItem.fromJson(
        Map<String, dynamic>.from(response.data as Map));
  }

  Future<ServiceItem> updateService(
    int id, {
    required int extensionServiceId,
    required List<int> tagIds,
    required String serviceArea,
    int? coverageRadiusKm,
    required String pricingModel,
    required String availability,
    File? image,
  }) async {
    final formData = FormData.fromMap({
      'extension_service_id': extensionServiceId,
      'tags[]': tagIds,
      'service_area': serviceArea,
      if (coverageRadiusKm != null) 'coverage_radius_km': coverageRadiusKm,
      'pricing_model': pricingModel,
      'availability': availability,
      if (image != null) 'image': await MultipartFile.fromFile(image.path),
      '_method': 'PUT',
    });
    final response = await _dio.post('/services/$id', data: formData);
    return ServiceItem.fromJson(
        Map<String, dynamic>.from(response.data as Map));
  }

  Future<void> deleteService(int id) => _dio.delete('/services/$id');
}

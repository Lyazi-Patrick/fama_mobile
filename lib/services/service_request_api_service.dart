import '../core/network/api_client.dart';
import '../models/service_request.dart';

class ServiceRequestApiService {
  final _dio = ApiClient.instance.dio;

  Future<List<ServiceRequestItem>> fetchMine() async {
    final response = await _dio.get('/service-requests/mine');
    final items = response.data['data'] as List<dynamic>;
    return items.map((e) => ServiceRequestItem.fromJson(e)).toList();
  }

  Future<List<ServiceRequestItem>> fetchIncoming() async {
    final response = await _dio.get('/service-requests/incoming');
    final items = response.data['data'] as List<dynamic>;
    return items.map((e) => ServiceRequestItem.fromJson(e)).toList();
  }

  Future<ServiceRequestItem> create({
    int? extensionWorkerId,
    required String description,
  }) async {
    final response = await _dio.post('/service-requests', data: {
      if (extensionWorkerId != null) 'extension_worker_id': extensionWorkerId,
      'description': description,
    });
    return ServiceRequestItem.fromJson(response.data);
  }

  /// action: 'accept' | 'complete' -- the real status enum only has
  /// pending/interested/completed, so decline/refer aren't supported
  /// (they existed in an earlier schema that was reverted).
  Future<ServiceRequestItem> respond({
    required int requestId,
    required String action,
  }) async {
    final response = await _dio.patch('/service-requests/$requestId/respond', data: {
      'action': action,
    });
    return ServiceRequestItem.fromJson(response.data);
  }
}

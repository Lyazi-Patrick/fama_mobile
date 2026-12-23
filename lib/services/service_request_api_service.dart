import '../core/network/api_client.dart';
import '../models/payment_status.dart';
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

  /// Worker quotes a price for the service request.
  Future<ServiceRequestItem> quote({
    required int requestId,
    required double amount,
  }) async {
    final response = await _dio.put('/service-requests/$requestId/quote', data: {
      'amount': amount,
    });
    return ServiceRequestItem.fromJson(response.data);
  }

  /// Farmer initiates mobile-money payment for the quoted amount.
  Future<PaymentStatus> pay(int requestId) async {
    final response = await _dio.post('/service-requests/$requestId/pay');
    return PaymentStatus.fromJson(response.data);
  }

  /// Fetch the current payment / escrow state for a request.
  Future<PaymentStatus?> fetchPaymentStatus(int requestId) async {
    final response = await _dio.get('/service-requests/$requestId/payment');
    if (response.data == null) return null;
    return PaymentStatus.fromJson(response.data);
  }

  /// Farmer confirms the work is done; releases the held payment.
  Future<ServiceRequestItem> complete(int requestId) async {
    final response = await _dio.patch('/service-requests/$requestId/complete');
    return ServiceRequestItem.fromJson(response.data);
  }

  /// Get the masked virtual number to call the other party.
  Future<CallInfo> fetchCallInfo(int requestId) async {
    final response = await _dio.get('/service-requests/$requestId/call-info');
    return CallInfo.fromJson(response.data);
  }
}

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

  /// Fresh single request including timeline events, for detail tracking.
  Future<ServiceRequestItem> fetchDetail(int requestId) async {
    final response = await _dio.get('/service-requests/$requestId');
    return ServiceRequestItem.fromJson(response.data as Map<String, dynamic>);
  }

  /// Worker accepts a pending request (optionally with a visit time).
  Future<ServiceRequestItem> accept({
    required int requestId,
    DateTime? scheduledAt,
    String? scheduleNote,
  }) async {
    final response =
        await _dio.post('/service-requests/$requestId/accept', data: {
      if (scheduledAt != null) 'scheduled_at': scheduledAt.toIso8601String(),
      if (scheduleNote != null && scheduleNote.trim().isNotEmpty)
        'schedule_note': scheduleNote.trim(),
    });
    return ServiceRequestItem.fromJson(response.data as Map<String, dynamic>);
  }

  /// Worker sets or reschedules the visit time; farmer is notified.
  Future<({ServiceRequestItem request, String action, String message})> schedule({
    required int requestId,
    required DateTime scheduledAt,
    String? scheduleNote,
  }) async {
    final response =
        await _dio.put('/service-requests/$requestId/schedule', data: {
      'scheduled_at': scheduledAt.toIso8601String(),
      if (scheduleNote != null && scheduleNote.trim().isNotEmpty)
        'schedule_note': scheduleNote.trim(),
    });
    final data = response.data as Map<String, dynamic>;
    final req = data['request'] is Map<String, dynamic>
        ? ServiceRequestItem.fromJson(data['request'] as Map<String, dynamic>)
        : await fetchDetail(requestId);
    return (
      request: req,
      action: data['action']?.toString() ?? 'scheduled',
      message: data['message']?.toString() ?? 'Visit time saved.',
    );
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

  /// Legacy respond action; worker quotes and declines use their own endpoints.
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

  /// Worker declines an assignment with a reason; FAMA auto-redispatchs to
  /// the next qualified specialist or routes it to the Admin Exception Queue.
  Future<({bool reassigned, String message})> decline({
    required int requestId,
    required String reason,
  }) async {
    final response = await _dio.post('/service-requests/$requestId/decline', data: {
      'decline_reason': reason,
    });
    return (
      reassigned: response.data['reassigned'] == true,
      message: response.data['message'] as String? ??
          'Request declined and sent to FAMA for reassignment.',
    );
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

  /// Farmer removes their own request from My Requests.
  Future<void> delete(int requestId) =>
      _dio.delete('/service-requests/$requestId');

  /// Worker deletes a received request from their own list without
  /// deleting the farmer's record. Unanswered requests are passed on.
  Future<String> dismiss({required int requestId}) async {
    final response =
        await _dio.delete('/service-requests/$requestId/dismiss');
    return response.data['message']?.toString() ??
        'Request deleted from your list.';
  }
}

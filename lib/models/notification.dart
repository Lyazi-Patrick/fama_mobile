/// Parses Laravel's standard database-notification shape. Every
/// notification class in app/Notifications/*.php stores a 'message'
/// string in its data payload -- that's the one field we can rely on
/// across all 11 different notification types without knowing which
/// specific one this is.
class NotificationItem {
  final String id;
  final String type;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  final int? serviceRequestId;

  NotificationItem({
    required this.id,
    required this.type,
    required this.message,
    required this.isRead,
    required this.createdAt,
    this.serviceRequestId,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json){
    final data = json['data'] as Map<String, dynamic>? ?? {};
    final fullType = json['type']?.toString() ?? '';
    final rawRequestId = data['service_request_id'];
    final serviceRequestId = rawRequestId is num
        ? rawRequestId.toInt()
        : int.tryParse(rawRequestId?.toString() ?? '');
    return NotificationItem(
      id: json['id']?.toString() ?? '',
      // 'App\Notifications\ServiceRequestReceived' -> 'ServiceRequestReceived'
      type: fullType.split('\\').last,
      message: data['message']?.toString() ?? 'You have a new notification.',
      isRead:json['read_at'] != null,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
      serviceRequestId: serviceRequestId != null && serviceRequestId > 0
          ? serviceRequestId
          : null,
    );
  }
}
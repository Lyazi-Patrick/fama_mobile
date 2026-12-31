import '../core/utils/parsing.dart';

class ServiceRequestEventItem {
  final int id;
  final String type;
  final String message;
  final DateTime? createdAt;
  final DateTime? scheduledAt;

  ServiceRequestEventItem({
    required this.id,
    required this.type,
    required this.message,
    this.createdAt,
    this.scheduledAt,
  });

  factory ServiceRequestEventItem.fromJson(Map<String, dynamic> json) {
    return ServiceRequestEventItem(
      id: asInt(json['id']),
      type: json['type']?.toString() ?? 'update',
      message: json['message']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      scheduledAt: json['scheduled_at'] != null
          ? DateTime.tryParse(json['scheduled_at'].toString())?.toLocal()
          : null,
    );
  }
}

class ServiceRequestItem {
  final int id;
  final int farmerId;
  final int extensionWorkerId;
  final String description;
  final String status;
  final double? agreedAmount;
  final DateTime? completedAt;
  final DateTime? createdAt;
  final DateTime? acceptedAt;
  final DateTime? scheduledAt;
  final String? scheduleNote;
  final String? farmerName;
  final String? extensionWorkerName;
  final String? proxyNumber;
  final List<ServiceRequestEventItem> events;

  ServiceRequestItem({
    required this.id,
    required this.farmerId,
    required this.extensionWorkerId,
    required this.description,
    required this.status,
    this.agreedAmount,
    this.completedAt,
    this.createdAt,
    this.acceptedAt,
    this.scheduledAt,
    this.scheduleNote,
    this.farmerName,
    this.extensionWorkerName,
    this.proxyNumber,
    this.events = const [],
  });

  factory ServiceRequestItem.fromJson(Map<String, dynamic> json) {
    final farmer = json['farmer'] as Map<String, dynamic>?;
    final worker = (json['extension_worker'] ?? json['extensionWorker'])
        as Map<String, dynamic>?;
    final callSession = (json['masked_call_session'] ?? json['maskedCallSession'])
        as Map<String, dynamic>?;
    final rawEvents = (json['events'] as List<dynamic>? ?? []);
    return ServiceRequestItem(
      id: asInt(json['id']),
      farmerId: asInt(json['farmer_id']),
      extensionWorkerId: asInt(json['extension_worker_id']),
      description: json['description'] ?? '',
      status: json['status'] ?? 'pending',
      agreedAmount: asDoubleOrNull(json['agreed_amount']),
      completedAt: json['completed_at'] != null
          ? DateTime.tryParse(json['completed_at'].toString())
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      acceptedAt: json['accepted_at'] != null
          ? DateTime.tryParse(json['accepted_at'].toString())
          : null,
      scheduledAt: json['scheduled_at'] != null
          ? DateTime.tryParse(json['scheduled_at'].toString())?.toLocal()
          : null,
      scheduleNote: json['schedule_note']?.toString(),
      farmerName: farmer?['name'],
      extensionWorkerName: worker?['name'],
      proxyNumber: callSession?['virtual_number'] as String?,
      events: rawEvents
          .whereType<Map<String, dynamic>>()
          .map(ServiceRequestEventItem.fromJson)
          .toList(),
    );
  }

  ServiceRequestItem copyWithEvents(List<ServiceRequestEventItem> newEvents) {
    return ServiceRequestItem(
      id: id,
      farmerId: farmerId,
      extensionWorkerId: extensionWorkerId,
      description: description,
      status: status,
      agreedAmount: agreedAmount,
      completedAt: completedAt,
      createdAt: createdAt,
      acceptedAt: acceptedAt,
      scheduledAt: scheduledAt,
      scheduleNote: scheduleNote,
      farmerName: farmerName,
      extensionWorkerName: extensionWorkerName,
      proxyNumber: proxyNumber,
      events: newEvents,
    );
  }
}

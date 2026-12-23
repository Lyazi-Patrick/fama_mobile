import '../core/utils/parsing.dart';

class ServiceRequestItem {
  final int id;
  final int farmerId;
  final int extensionWorkerId;
  final String description;
  final String status;
  final double? agreedAmount;
  final DateTime? completedAt;
  final DateTime? createdAt;
  final String? farmerName;
  final String? extensionWorkerName;
  final String? proxyNumber;

  ServiceRequestItem({
    required this.id,
    required this.farmerId,
    required this.extensionWorkerId,
    required this.description,
    required this.status,
    this.agreedAmount,
    this.completedAt,
    this.createdAt,
    this.farmerName,
    this.extensionWorkerName,
    this.proxyNumber,
  });

  factory ServiceRequestItem.fromJson(Map<String, dynamic> json) {
    final farmer = json['farmer'] as Map<String, dynamic>?;
    final worker = (json['extension_worker'] ?? json['extensionWorker']) as Map<String, dynamic>?;
    final callSession = (json['masked_call_session'] ?? json['maskedCallSession']) as Map<String, dynamic>?;
    return ServiceRequestItem(
      id: asInt(json['id']),
      farmerId: asInt(json['farmer_id']),
      extensionWorkerId: asInt(json['extension_worker_id']),
      description: json['description'] ?? '',
      status: json['status'] ?? 'pending',
      agreedAmount: asDoubleOrNull(json['agreed_amount']),
      completedAt: json['completed_at'] != null ? DateTime.tryParse(json['completed_at']) : null,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at']) : null,
      farmerName: farmer?['name'],
      extensionWorkerName: worker?['name'],
      proxyNumber: callSession?['virtual_number'] as String?,
    );
  }
}

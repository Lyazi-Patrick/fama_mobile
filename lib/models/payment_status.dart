import '../core/utils/parsing.dart';

/// Mirrors the Payment model's status enum: pending (farmer hasn't
/// authorized yet), held (escrow -- authorized, sitting in FAMA's
/// wallet), released (paid out to worker/dealer), refunded, failed.
class PaymentStatus {
  final int id;
  final String status;
  final double amount;
  final double commissionAmount;

  PaymentStatus({
    required this.id,
    required this.status,
    required this.amount,
    required this.commissionAmount,
  });

  double get payoutAmount => amount - commissionAmount;

  factory PaymentStatus.fromJson(Map<String, dynamic> json) {
    return PaymentStatus(
      id: asInt(json['id']),
      status: json['status'] ?? 'pending',
      amount: asDoubleOrNull(json['amount']) ?? 0,
      commissionAmount: asDoubleOrNull(json['commission_amount']) ?? 0,
    );
  }
}

/// The shared FAMA virtual number to call for a given service request --
/// never the other party's real number. Dialed via the phone's native
/// dialer (tel: scheme), not through the app itself.
class CallInfo {
  final bool active;
  final String? virtualNumber;
  final DateTime? expiresAt;

  CallInfo({required this.active, this.virtualNumber, this.expiresAt});

  factory CallInfo.fromJson(Map<String, dynamic> json) {
    return CallInfo(
      active: json['active'] ?? false,
      virtualNumber: json['virtual_number'],
      expiresAt: json['expires_at'] != null ? DateTime.tryParse(json['expires_at']) : null,
    );
  }
}

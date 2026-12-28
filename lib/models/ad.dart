import '../core/utils/parsing.dart';

class AdItem {
  final int id;
  final String title;
  final String description;
  final String? ctaText;
  final String? destinationUrl;
  final String placement;
  final DateTime? expiresAt;
  final String? imagePath;
  final String status;
  final bool needsReview;
  final String? reviewReason;
  final int clickCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? advertiserRole;
  final int amountUgx;
  final String currency;
  final String paymentStatus;
  final String? paymentProvider;
  final String? paymentReference;
  final DateTime? paidAt;
  final String? paymentFailureReason;

  AdItem({
    required this.id,
    this.title = '',
    required this.description,
    this.ctaText,
    this.destinationUrl,
    this.placement = 'dashboard',
    this.expiresAt,
    this.imagePath,
    required this.status,
    this.needsReview = false,
    this.reviewReason,
    this.clickCount = 0,
    this.createdAt,
    this.updatedAt,
    this.advertiserRole,
    this.amountUgx = 0,
    this.currency = 'UGX',
    this.paymentStatus = 'unpaid',
    this.paymentProvider,
    this.paymentReference,
    this.paidAt,
    this.paymentFailureReason,
  });

  factory AdItem.fromJson(Map<String, dynamic> json) => AdItem(
        id: asInt(json['id']),
        title: json['title']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        ctaText: json['cta_text']?.toString(),
        destinationUrl: json['destination_url']?.toString(),
        placement: json['placement']?.toString() ?? 'dashboard',
        expiresAt: DateTime.tryParse(json['expires_at']?.toString() ?? ''),
        imagePath: json['image_path']?.toString(),
        status: json['status']?.toString() ?? 'pending',
        needsReview: json['needs_review'] == true ||
            json['needs_review']?.toString() == '1',
        reviewReason: json['review_reason']?.toString(),
        clickCount: asInt(json['click_count']),
        createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
        updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
        advertiserRole: json['advertiser_role']?.toString(),
        amountUgx: asInt(json['amount_ugx']),
        currency: json['currency']?.toString() ?? 'UGX',
        paymentStatus: json['payment_status']?.toString() ?? 'unpaid',
        paymentProvider: json['payment_provider']?.toString(),
        paymentReference: json['payment_reference']?.toString(),
        paidAt: DateTime.tryParse(json['paid_at']?.toString() ?? ''),
        paymentFailureReason: json['payment_failure_reason']?.toString(),
      );

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
  bool get isNeedsReview => needsReview && status == 'pending';
  bool get isPaymentSettled => const {
        'paid',
        'bypassed',
        'legacy_paid',
      }.contains(paymentStatus);
  bool get isAwaitingPayment =>
      ['unpaid', 'pending', 'failed'].contains(paymentStatus);

  String get displayTitle =>
      title.trim().isNotEmpty ? title.trim() : description;

  bool get isExpired =>
      expiresAt != null && !expiresAt!.isAfter(DateTime.now());

  /// Approved, paid and still inside the campaign window — currently in rotation.
  bool get isLive =>
      status == 'approved' && isPaymentSettled && !isExpired;

  String get statusLabel {
    if (isNeedsReview) return 'Needs review';
    switch (status) {
      case 'approved':
        return 'Approved';
      case 'rejected':
        return 'Rejected';
      default:
        return 'Pending';
    }
  }

  /// Advertiser-facing status explaining why an approved ad may not be showing.
  String get visibilityLabel {
    if (isLive) return 'Live';
    if (status == 'approved' && !isPaymentSettled) {
      return 'Approved · Awaiting payment';
    }
    if (status == 'approved' && isExpired) {
      return 'Approved · Expired';
    }
    return statusLabel;
  }

  String get paymentStatusLabel {
    switch (paymentStatus) {
      case 'paid':
        return 'Paid';
      case 'bypassed':
        return 'Test mode (waived)';
      case 'legacy_paid':
        return 'Paid (legacy)';
      case 'pending':
        return 'Awaiting MoMo';
      case 'failed':
        return 'Payment failed';
      default:
        return 'Unpaid';
    }
  }

  String get formattedPrice {
    final amount = amountUgx > 0 ? amountUgx : 10000;
    final withCommas = amount.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );
    return '$currency $withCommas';
  }

  String get formattedDate {
    final date = createdAt;
    if (date == null) return '';
    return '${date.day.toString().padLeft(2, '0')} ${_month(date.month)} ${date.year}';
  }

  String get formattedTime {
    final date = createdAt;
    if (date == null) return '';
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  bool get wasUpdated =>
      updatedAt != null &&
      createdAt != null &&
      updatedAt!.difference(createdAt!).inSeconds > 1;

  static String _month(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[(month - 1).clamp(0, 11)];
  }
}

/// FAMA-managed campaign settings returned by GET /api/ads/quote.
class AdQuote {
  final String advertiserRole;
  final String roleLabel;
  final String intro;
  final int amountUgx;
  final String currency;
  final String priceLabel;
  final int durationDays;
  final String durationLabel;
  final String ctaText;
  final String destinationUrl;
  final String destinationLabel;
  final String placement;
  final String placementLabel;
  final String paymentProviderLabel;
  final bool paymentBypass;
  final bool momoConfigured;

  const AdQuote({
    required this.advertiserRole,
    required this.roleLabel,
    required this.intro,
    required this.amountUgx,
    required this.currency,
    required this.priceLabel,
    required this.durationDays,
    required this.durationLabel,
    required this.ctaText,
    required this.destinationUrl,
    required this.destinationLabel,
    required this.placement,
    required this.placementLabel,
    required this.paymentProviderLabel,
    required this.paymentBypass,
    required this.momoConfigured,
  });

  factory AdQuote.fromJson(Map<String, dynamic> json) => AdQuote(
        advertiserRole: json['advertiser_role']?.toString() ?? 'input_dealer',
        roleLabel: json['role_label']?.toString() ?? 'Input dealer campaign',
        intro: json['intro']?.toString() ?? '',
        amountUgx: asInt(json['amount_ugx']),
        currency: json['currency']?.toString() ?? 'UGX',
        priceLabel: json['price_label']?.toString() ?? 'UGX 10,000',
        durationDays: asInt(json['duration_days']),
        durationLabel: json['duration_label']?.toString() ?? '30 days',
        ctaText: json['cta_text']?.toString() ?? 'Shop on FAMA',
        destinationUrl: json['destination_url']?.toString() ?? '/marketplace',
        destinationLabel:
            json['destination_label']?.toString() ?? 'FAMA Marketplace',
        placement: json['placement']?.toString() ?? 'dashboard',
        placementLabel: json['placement_label']?.toString() ?? 'Dashboards',
        paymentProviderLabel:
            json['payment_provider_label']?.toString() ?? 'MTN MoMo',
        paymentBypass: json['payment_bypass'] == true ||
            json['payment_bypass']?.toString() == '1',
        momoConfigured: json['momo_configured'] == true ||
            json['momo_configured']?.toString() == '1',
      );

  bool get isWorkerCampaign => advertiserRole == 'extension_worker';
}

class AdSubmitResult {
  final AdItem ad;
  final String message;
  final String status;
  final bool paymentRequired;

  const AdSubmitResult({
    required this.ad,
    required this.message,
    required this.status,
    this.paymentRequired = false,
  });
}

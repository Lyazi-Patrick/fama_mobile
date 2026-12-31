import '../core/utils/parsing.dart';

enum ChatRole { user, assistant }

class ChatMessage {
  final ChatRole role;
  final String text;
  final List<RecommendedProvider> providers;
  final List<RecommendedProduct> products;
  final ActionDraft? draft;
  final bool draftConfirmed;
  final String? confirmMessage;
  final bool isError;
  final bool concluded;
  final bool requestSent;
  final String? assignedWorker;

  ChatMessage({
    required this.role,
    required this.text,
    this.providers = const [],
    this.products = const [],
    this.draft,
    this.draftConfirmed = false,
    this.confirmMessage,
    this.isError = false,
    this.concluded = false,
    this.requestSent = false,
    this.assignedWorker,
  });

  ChatMessage copyWith({
    bool? draftConfirmed,
    String? confirmMessage,
    bool? requestSent,
    String? assignedWorker,
  }) {
    return ChatMessage(
      role: role,
      text: text,
      providers: providers,
      products: products,
      draft: draft,
      draftConfirmed: draftConfirmed ?? this.draftConfirmed,
      confirmMessage: confirmMessage ?? this.confirmMessage,
      isError: isError,
      concluded: concluded,
      requestSent: requestSent ?? this.requestSent,
      assignedWorker: assignedWorker ?? this.assignedWorker,
    );
  }

  factory ChatMessage.assistant(
    String text, {
    List<RecommendedProvider> providers = const [],
    List<RecommendedProduct> products = const [],
    ActionDraft? draft,
    bool concluded = false,
  }) =>
      ChatMessage(
        role: ChatRole.assistant,
        text: text,
        providers: providers,
        products: products,
        draft: draft,
        concluded: concluded,
      );

  factory ChatMessage.user(String text) =>
      ChatMessage(role: ChatRole.user, text: text);

  factory ChatMessage.error(String text) =>
      ChatMessage(role: ChatRole.assistant, text: text, isError: true);

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      role: json['role'] == 'user' ? ChatRole.user : ChatRole.assistant,
      text: json['content'] ?? '',
    );
  }
}

class ConversationSummary {
  final int id;
  final String status;
  final DateTime updatedAt;
  final String? preview;

  ConversationSummary({
    required this.id,
    required this.status,
    required this.updatedAt,
    this.preview,
  });

  factory ConversationSummary.fromJson(Map<String, dynamic> json) {
    return ConversationSummary(
      id: asInt(json['id']),
      status: json['status'] ?? 'active',
      updatedAt: DateTime.tryParse(json['updated_at'] ?? '') ?? DateTime.now(),
      preview: json['preview'],
    );
  }
}

/// Real specialist returned by `search_specialists` (live DB rows only).
class RecommendedProvider {
  final int id;
  final String name;
  final List<String> specializations;
  final List<String> serviceArea;
  final double? distanceKm;
  final double? rating;
  final int ratingCount;
  final int completedJobs;
  final double? responseHours;
  final String? pricingModel;

  int get workerId => id;

  RecommendedProvider({
    required this.id,
    required this.name,
    this.specializations = const [],
    this.serviceArea = const [],
    this.distanceKm,
    this.rating,
    this.ratingCount = 0,
    this.completedJobs = 0,
    this.responseHours,
    this.pricingModel,
  });

  factory RecommendedProvider.fromJson(Map<String, dynamic> json) {
    return RecommendedProvider(
      id: asInt(json['worker_id'] ?? json['id']),
      name: json['name'] ?? 'Extension specialist',
      specializations: (json['specializations'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      serviceArea: (json['service_area'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      distanceKm: asDoubleOrNull(json['distance_km']),
      rating: asDoubleOrNull(json['rating']),
      ratingCount: asInt(json['rating_count']),
      completedJobs: asInt(json['completed_jobs']),
      responseHours: asDoubleOrNull(json['response_hours']),
      pricingModel: json['pricing_model'],
    );
  }
}

/// Real published listing / approved product with its depot or outlet name.
class RecommendedProduct {
  final String sourceType;
  final int sourceId;
  final String title;
  final double? price;
  final String? unit;
  final String? outletName;
  final String? district;
  final String? url;

  RecommendedProduct({
    required this.sourceType,
    required this.sourceId,
    required this.title,
    this.price,
    this.unit,
    this.outletName,
    this.district,
    this.url,
  });

  factory RecommendedProduct.fromJson(Map<String, dynamic> json) {
    return RecommendedProduct(
      sourceType: json['source_type'] ?? 'market_listing',
      sourceId: asInt(json['source_id']),
      title: json['title'] ?? 'FAMA product',
      price: asDoubleOrNull(json['price']),
      unit: json['unit'],
      outletName: json['outlet_name'],
      district: json['district'],
      url: json['url'],
    );
  }
}

/// Server-side draft awaiting an explicit farmer Confirm tap.
class ActionDraft {
  final int draftId;
  final String actionType;
  final String heading;
  final String task;
  final String area;
  final String pricing;
  final String privacy;
  final bool eligible;
  final String? expiresAt;

  ActionDraft({
    required this.draftId,
    required this.actionType,
    required this.heading,
    required this.task,
    required this.area,
    required this.pricing,
    required this.privacy,
    this.eligible = true,
    this.expiresAt,
  });

  factory ActionDraft.fromJson(Map<String, dynamic> json) {
    final summary = (json['summary'] as Map<String, dynamic>?) ?? {};
    return ActionDraft(
      draftId: asInt(json['draft_id']),
      actionType: json['action_type'] ?? 'service_request',
      heading: summary['heading'] ?? 'Confirm details',
      task: summary['task'] ?? '',
      area: summary['area'] ?? '',
      pricing: summary['pricing'] ?? '',
      privacy: summary['privacy'] ?? '',
      eligible: summary['eligible'] != false,
      expiresAt: json['expires_at'],
    );
  }
}

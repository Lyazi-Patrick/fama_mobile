import '../core/utils/parsing.dart';

enum ChatRole { user, assistant }

class ChatMessage {
  final ChatRole role;
  final String text;
  final List<RecommendedProvider> providers;
  final bool isError;
  final bool concluded;
  final bool requestSent;
  final String? assignedWorker;

  ChatMessage({
    required this.role,
    required this.text,
    this.providers = const [],
    this.isError = false,
    this.concluded = false,
    this.requestSent = false,
    this.assignedWorker,
  });

  ChatMessage copyWith({
    bool? requestSent,
    String? assignedWorker,
  }) {
    return ChatMessage(
      role: role,
      text: text,
      providers: providers,
      isError: isError,
      concluded: concluded,
      requestSent: requestSent ?? this.requestSent,
      assignedWorker: assignedWorker ?? this.assignedWorker,
    );
  }

  factory ChatMessage.assistant(
    String text, {
    List<RecommendedProvider> providers = const [],
    bool concluded = false,
  }) =>
      ChatMessage(
        role: ChatRole.assistant,
        text: text,
        providers: providers,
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

class RecommendedProvider {
  final int id;
  final String name;
  final String? specialization;
  final String? extensionService;
  final double? distanceKm;

  int get workerId => id;

  RecommendedProvider({
    required this.id,
    required this.name,
    this.specialization,
    this.extensionService,
    this.distanceKm,
  });

  factory RecommendedProvider.fromJson(Map<String, dynamic> json) {
    return RecommendedProvider(
      id: asInt(json['id']),
      name: json['name'] ?? 'Extension specialist',
      specialization: json['specialization'],
      extensionService: json['extension_service'],
      distanceKm: asDoubleOrNull(json['distance_km']),
    );
  }
}

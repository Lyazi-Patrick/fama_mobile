import '../core/utils/parsing.dart';

enum ChatRole { user, assistant }

/// A single turn in the assistant conversation. `providers` is only
/// populated on an assistant message that concludes the conversation with
/// recommendations (see RecommendedProvider) -- most assistant messages
/// are just a clarifying question or piece of feedback and leave it empty.
class ChatMessage {
  final ChatRole role;
  final String text;
  final List<RecommendedProvider> providers;
  final bool isError;

  ChatMessage({
    required this.role,
    required this.text,
    this.providers = const [],
    this.isError = false,
  });

  factory ChatMessage.assistant(
    String text, {
    List<RecommendedProvider> providers = const [],
  }) =>
      ChatMessage(role: ChatRole.assistant, text: text, providers: providers);

  factory ChatMessage.user(String text) =>
      ChatMessage(role: ChatRole.user, text: text);

  factory ChatMessage.error(String text) =>
      ChatMessage(role: ChatRole.assistant, text: text, isError: true);

  /// Parses a message as returned by GET /assistant/conversations/{id}
  /// (role/content only -- past messages never carry providers, those were
  /// only ever attached to the live turn that produced them).
  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      role: json['role'] == 'user' ? ChatRole.user : ChatRole.assistant,
      text: json['content'] ?? '',
    );
  }
}

/// One row in the "past chats" history list -- a lightweight summary, not
/// the full message thread (see AssistantApiService.fetchConversation for
/// loading the full thread once the farmer taps into one).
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

/// A verified extension worker the assistant is recommending, ranked by
/// distance from the farmer. Mirrors the shape returned by
/// /api/extension-workers/nearby, scoped server-side to status=approved.
class RecommendedProvider {
  final int workerId;
  final String name;
  final String? specialization;
  final String? extensionService;
  final double? distanceKm;

  RecommendedProvider({
    required this.workerId,
    required this.name,
    this.specialization,
    this.extensionService,
    this.distanceKm,
  });

  factory RecommendedProvider.fromJson(Map<String, dynamic> json) {
    return RecommendedProvider(
      workerId: asInt(json['id']),
      name: json['name'] ?? 'Extension worker',
      specialization: json['specialization'],
      extensionService: json['extension_service'],
      distanceKm: asDoubleOrNull(json['distance_km']),
    );
  }
}

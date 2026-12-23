import '../core/network/api_client.dart';
import '../models/chat_message.dart';

/// Result of one turn: either the assistant is still gathering information
/// (status == 'asking'), or it has concluded and is handing back a list of
/// nearby verified providers alongside its feedback (status == 'concluded').
class AssistantTurnResult {
  final int conversationId;
  final String reply;
  final bool concluded;
  final List<RecommendedProvider> providers;

  AssistantTurnResult({
    required this.conversationId,
    required this.reply,
    required this.concluded,
    this.providers = const [],
  });
}

/// Talks to the backend RAG agent. This assumes a not-yet-built endpoint,
/// POST /api/assistant/messages, documented in KB-agent build notes:
///
///   Request:  { "conversation_id": int|null, "message": string }
///   Response: {
///     "conversation_id": int,
///     "reply": string,
///     "status": "asking" | "concluded",
///     "providers": [ { id, name, specialization, extension_service, distance_km }, ... ]
///   }
///
/// "providers" is only present/non-empty when status == "concluded".
/// conversation_id is null on the first call and the backend creates one;
/// pass it back on every follow-up call so the agent has the full history.
class AssistantApiService {
  final _dio = ApiClient.instance.dio;

  Future<AssistantTurnResult> sendMessage({
    required int? conversationId,
    required String message,
  }) async {
    final response = await _dio.post('/assistant/messages', data: {
      'conversation_id': conversationId,
      'message': message,
    });

    final data = response.data as Map<String, dynamic>;
    final providersJson = data['providers'] as List<dynamic>? ?? [];

    return AssistantTurnResult(
      conversationId: data['conversation_id'] as int,
      reply: data['reply'] as String? ?? '',
      concluded: data['status'] == 'concluded',
      providers: providersJson
          .map((p) => RecommendedProvider.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }

  /// GET /api/assistant/conversations -- past conversations, newest first.
  /// Response is a Laravel paginator; we only need the `data` array here.
  Future<List<ConversationSummary>> fetchHistory() async {
    final response = await _dio.get('/assistant/conversations');
    final data = response.data as Map<String, dynamic>;
    final items = data['data'] as List<dynamic>? ?? [];
    return items
        .map((c) => ConversationSummary.fromJson(c as Map<String, dynamic>))
        .toList();
  }

  /// GET /api/assistant/conversations/{id} -- full message thread for one
  /// past conversation, so the farmer can reopen it and keep chatting.
  Future<List<ChatMessage>> fetchConversation(int conversationId) async {
    final response = await _dio.get('/assistant/conversations/$conversationId');
    final data = response.data as Map<String, dynamic>;
    final items = data['messages'] as List<dynamic>? ?? [];
    return items.map((m) => ChatMessage.fromJson(m as Map<String, dynamic>)).toList();
  }

  /// DELETE /api/assistant/conversations/{id}
  Future<void> deleteConversation(int conversationId) async {
    await _dio.delete('/assistant/conversations/$conversationId');
  }
}

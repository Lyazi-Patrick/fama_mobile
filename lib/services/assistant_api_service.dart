import '../core/network/api_client.dart';
import '../models/chat_message.dart';

/// Result of one turn from the database-grounded FAMA agent.
/// Structured cards come from deterministic Laravel services; the model only
/// writes the plain-language reply and selects named tools.
class AssistantTurnResult {
  final int conversationId;
  final String reply;
  final bool concluded;
  final List<RecommendedProvider> providers;
  final List<RecommendedProduct> products;
  final ActionDraft? draft;

  AssistantTurnResult({
    required this.conversationId,
    required this.reply,
    required this.concluded,
    this.providers = const [],
    this.products = const [],
    this.draft,
  });
}

/// Payload returned after the farmer taps Confirm on a draft.
class DraftConfirmResult {
  final String type;
  final String message;
  final int id;
  final String url;

  DraftConfirmResult({
    required this.type,
    required this.message,
    required this.id,
    required this.url,
  });
}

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

    return _parseTurn(response.data as Map<String, dynamic>);
  }

  AssistantTurnResult _parseTurn(Map<String, dynamic> data) {
    final cards = (data['cards'] as Map<String, dynamic>?) ?? {};
    final workerSource = cards['workers'] ?? data['providers'] ?? [];
    final productSource = cards['products'] ?? [];
    final drafts = (cards['drafts'] as List<dynamic>?) ?? (data['drafts'] as List<dynamic>? ?? []);

    return AssistantTurnResult(
      conversationId: (data['conversation_id'] as num).toInt(),
      reply: data['reply'] as String? ?? '',
      concluded: data['status'] == 'concluded',
      providers: (workerSource as List<dynamic>)
          .map((p) => RecommendedProvider.fromJson(p as Map<String, dynamic>))
          .toList(),
      products: (productSource as List<dynamic>)
          .map((p) => RecommendedProduct.fromJson(p as Map<String, dynamic>))
          .toList(),
      draft: drafts.isNotEmpty
          ? ActionDraft.fromJson(drafts.first as Map<String, dynamic>)
          : null,
    );
  }

  /// Button taps prepare server-side drafts only — nothing is booked yet.
  Future<ActionDraft> prepareRequest({
    required int? conversationId,
    required String description,
    int? workerId,
  }) async {
    final response = await _dio.post('/assistant/prepare-request', data: {
      'conversation_id': conversationId,
      'description': description,
      if (workerId != null) 'worker_id': workerId,
    });
    return ActionDraft.fromJson((response.data as Map<String, dynamic>)['draft'] as Map<String, dynamic>);
  }

  Future<ActionDraft> prepareOrder({
    required int? conversationId,
    required String sourceType,
    required int sourceId,
    int quantity = 1,
    String fulfilment = 'pickup',
  }) async {
    final response = await _dio.post('/assistant/prepare-order', data: {
      'conversation_id': conversationId,
      'source_type': sourceType,
      'source_id': sourceId,
      'quantity': quantity,
      'fulfilment': fulfilment,
    });
    return ActionDraft.fromJson((response.data as Map<String, dynamic>)['draft'] as Map<String, dynamic>);
  }

  /// The only call that commits a real service request or depot order.
  Future<DraftConfirmResult> confirmDraft(int draftId) async {
    final response = await _dio.post('/assistant/drafts/$draftId/confirm');
    final data = response.data as Map<String, dynamic>;
    return DraftConfirmResult(
      type: data['type'] ?? 'service_request',
      message: data['message'] ?? 'Confirmed and sent through FAMA.',
      id: (data['id'] as num?)?.toInt() ?? 0,
      url: data['url'] ?? '',
    );
  }

  Future<List<ConversationSummary>> fetchHistory() async {
    final response = await _dio.get('/assistant/conversations');
    final data = response.data as Map<String, dynamic>;
    final items = data['data'] as List<dynamic>? ?? [];
    return items
        .map((c) => ConversationSummary.fromJson(c as Map<String, dynamic>))
        .toList();
  }

  Future<List<ChatMessage>> fetchConversation(int conversationId) async {
    final response = await _dio.get('/assistant/conversations/$conversationId');
    final data = response.data as Map<String, dynamic>;
    final items = data['messages'] as List<dynamic>? ?? [];
    return items.map((m) => ChatMessage.fromJson(m as Map<String, dynamic>)).toList();
  }

  Future<void> deleteConversation(int conversationId) async {
    await _dio.delete('/assistant/conversations/$conversationId');
  }
}

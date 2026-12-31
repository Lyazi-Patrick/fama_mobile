import 'package:flutter/foundation.dart';
import '../../models/chat_message.dart';
import '../../services/assistant_api_service.dart';

/// Mobile chat for the database-grounded FAMA farmer agent.
///
/// Every real-world action goes through a server-side draft and an explicit
/// farmer Confirm tap (`confirmDraft`). The agent never books silently.
class AssistantChatProvider extends ChangeNotifier {
  AssistantChatProvider({int? conversationId}) : _conversationId = conversationId {
    if (conversationId != null) {
      _loadHistory(conversationId);
    } else {
      _addWelcomeMessage();
    }
  }

  final _service = AssistantApiService();
  final List<ChatMessage> _messages = [];
  int? _conversationId;
  bool _sending = false;
  bool _submittingRequest = false;
  bool _loadingHistory = false;
  bool _concluded = false;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get sending => _sending;
  bool get submittingRequest => _submittingRequest;
  bool get loadingHistory => _loadingHistory;
  bool get concluded => _concluded;

  void _addWelcomeMessage() {
    _messages.add(ChatMessage.assistant(
      "Hi! Tell me what's going on with your crops or livestock — or what you need done — "
      "and I'll help with practical advice, verified specialists and real FAMA depot listings.",
    ));
  }

  void resetChat() {
    _conversationId = null;
    _concluded = false;
    _sending = false;
    _submittingRequest = false;
    _messages.clear();
    _addWelcomeMessage();
    notifyListeners();
  }

  Future<void> _loadHistory(int conversationId) async {
    _loadingHistory = true;
    notifyListeners();
    try {
      final history = await _service.fetchConversation(conversationId);
      _messages.addAll(history);
    } catch (e) {
      _messages.add(ChatMessage.error(
        "Couldn't load this conversation. Please check your connection and try again.",
      ));
    } finally {
      _loadingHistory = false;
      notifyListeners();
    }
  }

  String get originalProblem =>
      _messages.firstWhere((m) => m.role == ChatRole.user, orElse: () => ChatMessage.user('')).text;

  String buildRequestDescription() {
    final userLines = _messages
        .where((m) => m.role == ChatRole.user && m.text.trim().isNotEmpty)
        .map((m) => m.text.trim())
        .toList();
    return userLines.isNotEmpty ? userLines.join(' — ') : originalProblem;
  }

  Future<void> sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _sending) return;

    _messages.add(ChatMessage.user(trimmed));
    _sending = true;
    notifyListeners();

    try {
      final result = await _service.sendMessage(
        conversationId: _conversationId,
        message: trimmed,
      );
      _conversationId = result.conversationId;
      _concluded = result.concluded;
      _messages.add(ChatMessage.assistant(
        result.reply,
        providers: result.providers,
        products: result.products,
        draft: result.draft,
        concluded: result.concluded,
      ));
    } catch (e) {
      _messages.add(ChatMessage.error(
        "Sorry, I couldn't reach the assistant just now. Please check your "
        "connection and try again.",
      ));
    } finally {
      _sending = false;
      notifyListeners();
    }
  }

  void _addDraft(ActionDraft draft) {
    _messages.add(ChatMessage.assistant(
      "I've prepared the details below. Please review and tap Confirm before anything is sent.",
      draft: draft,
    ));
  }

  Future<void> prepareRequestForProvider(int workerId) async {
    final description = buildRequestDescription();
    if (description.isEmpty || _submittingRequest) return;
    _submittingRequest = true;
    notifyListeners();
    try {
      final draft = await _service.prepareRequest(
        conversationId: _conversationId,
        description: description,
        workerId: workerId,
      );
      _addDraft(draft);
    } catch (_) {
      _messages.add(ChatMessage.error('Could not prepare that request. Please try again.'));
    } finally {
      _submittingRequest = false;
      notifyListeners();
    }
  }

  Future<void> prepareGeneralRequest() async {
    final description = buildRequestDescription();
    if (description.isEmpty || _submittingRequest) return;
    _submittingRequest = true;
    notifyListeners();
    try {
      final draft = await _service.prepareRequest(
        conversationId: _conversationId,
        description: description,
      );
      _addDraft(draft);
    } catch (_) {
      _messages.add(ChatMessage.error('Could not prepare that request. Please try again.'));
    } finally {
      _submittingRequest = false;
      notifyListeners();
    }
  }

  Future<void> prepareOrderForProduct(RecommendedProduct product) async {
    if (_submittingRequest) return;
    _submittingRequest = true;
    notifyListeners();
    try {
      final draft = await _service.prepareOrder(
        conversationId: _conversationId,
        sourceType: product.sourceType,
        sourceId: product.sourceId,
      );
      _addDraft(draft);
    } catch (_) {
      _messages.add(ChatMessage.error('Could not prepare that order. Please try again.'));
    } finally {
      _submittingRequest = false;
      notifyListeners();
    }
  }

  Future<void> confirmDraft(int messageIndex) async {
    if (messageIndex < 0 || messageIndex >= _messages.length || _submittingRequest) return;
    final draft = _messages[messageIndex].draft;
    if (draft == null || _messages[messageIndex].draftConfirmed) return;

    _submittingRequest = true;
    notifyListeners();
    try {
      final result = await _service.confirmDraft(draft.draftId);
      _messages[messageIndex] = _messages[messageIndex].copyWith(
        draftConfirmed: true,
        confirmMessage: result.message,
      );
    } catch (_) {
      _messages.add(ChatMessage.error(
        'That confirmation could not be completed. Please try again.',
      ));
    } finally {
      _submittingRequest = false;
      notifyListeners();
    }
  }
}

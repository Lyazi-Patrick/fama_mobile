import 'package:flutter/foundation.dart';
import '../../models/chat_message.dart';
import '../../services/assistant_api_service.dart';
import '../../services/service_request_api_service.dart';

class AssistantChatProvider extends ChangeNotifier {
  AssistantChatProvider({int? conversationId}) : _conversationId = conversationId {
    if (conversationId != null) {
      _loadHistory(conversationId);
    } else {
      _addWelcomeMessage();
    }
  }

  final _service = AssistantApiService();
  final _requestService = ServiceRequestApiService();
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
      "Hi! Tell me what's going on with your crops or livestock and I'll "
      "do my best to help — I may ask a few follow-up questions first.",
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

  Future<void> submitGeneralRequest(int messageIndex) async {
    if (messageIndex < 0 || messageIndex >= _messages.length) return;
    if (_submittingRequest || _messages[messageIndex].requestSent) return;

    final description = buildRequestDescription();
    if (description.isEmpty) return;

    _submittingRequest = true;
    notifyListeners();

    try {
      final created = await _requestService.create(description: description);
      _messages[messageIndex] = _messages[messageIndex].copyWith(
        requestSent: true,
        assignedWorker: created.extensionWorkerName,
      );
    } catch (_) {
      _messages.add(ChatMessage.error(
        'Could not submit your service request right now. Please try again.',
      ));
    } finally {
      _submittingRequest = false;
      notifyListeners();
    }
  }
}

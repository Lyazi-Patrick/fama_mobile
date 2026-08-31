import 'package:flutter/foundation.dart';
import '../../models/chat_message.dart';
import '../../services/assistant_api_service.dart';

/// Owns the message history and in-flight state for one chat session with
/// the RAG agent. Created fresh (no id) for a new conversation, or with an
/// existing [conversationId] to reopen a past one from the history list --
/// either way it's a new provider instance per screen visit, so state never
/// leaks between chats.
class AssistantChatProvider extends ChangeNotifier {
  AssistantChatProvider({int? conversationId}) : _conversationId = conversationId {
    if (conversationId != null) {
      _loadHistory(conversationId);
    } else {
      _messages.add(ChatMessage.assistant(
        "Hi! Tell me what's going on with your crops or livestock and I'll "
        "do my best to help — I may ask a few follow-up questions first.",
      ));
    }
  }

  final _service = AssistantApiService();
  final List<ChatMessage> _messages = [];
  int? _conversationId;
  bool _sending = false;
  bool _loadingHistory = false;
  bool _concluded = false;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get sending => _sending;
  bool get loadingHistory => _loadingHistory;
  bool get concluded => _concluded;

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

  /// The farmer's first message, used as the description when they request
  /// a recommended specialist -- gives the worker the original context
  /// instead of just "Connection requested via Ask FAMA".
  String get originalProblem =>
      _messages.firstWhere((m) => m.role == ChatRole.user, orElse: () => ChatMessage.user('')).text;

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
      _messages.add(ChatMessage.assistant(result.reply, providers: result.providers));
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
}

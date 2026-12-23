import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/fama_theme.dart';
import 'assistant_chat_provider.dart';
import 'assistant_history_screen.dart';
import 'chat_bubble.dart';

/// Full-screen chat with the RAG agent, opened either from the floating
/// bubble in HomeShell for a new conversation (mirrors how the Meta AI
/// bubble opens a full chat in WhatsApp), or from AssistantHistoryScreen
/// with [conversationId] set to reopen a past one.
class AssistantChatScreen extends StatelessWidget {
  const AssistantChatScreen({super.key, this.conversationId});

  final int? conversationId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AssistantChatProvider(conversationId: conversationId),
      child: const _AssistantChatView(),
    );
  }
}

class _AssistantChatView extends StatefulWidget {
  const _AssistantChatView();

  @override
  State<_AssistantChatView> createState() => _AssistantChatViewState();
}

class _AssistantChatViewState extends State<_AssistantChatView> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    _controller.clear();
    await context.read<AssistantChatProvider>().sendMessage(text);
    _scrollToBottom();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<AssistantChatProvider>();
    _scrollToBottom();

    return Scaffold(
      backgroundColor: FamaColors.background,
      appBar: AppBar(
        title: Row(
          children: [
            const CircleAvatar(
              radius: 16,
              backgroundColor: FamaColors.primary,
              child: Icon(Icons.eco, size: 18, color: FamaColors.onPrimary),
            ),
            const SizedBox(width: 10),
            Text(AppStrings.tr(context, 'Ask FAMA')),
          ],
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.tr(context, 'Past chats'),
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AssistantHistoryScreen()),
            ),
          ),
          IconButton(
            tooltip: AppStrings.tr(context, 'New Chat'),
            icon: const Icon(Icons.add_comment_outlined),
            onPressed: () => context.read<AssistantChatProvider>().resetChat(),
          ),
        ],
      ),
      body: SafeArea(
        child: chat.loadingHistory
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      itemCount: chat.messages.length + (chat.sending ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == chat.messages.length) {
                          return const TypingBubble();
                        }
                        final message = chat.messages[index];
                        return ChatBubble(
                          message: message,
                          messageIndex: index,
                          isLastMessage: index == chat.messages.length - 1,
                          originalProblem: chat.originalProblem,
                        );
                      },
                    ),
                  ),
                  _Composer(controller: _controller, onSend: _send, enabled: !chat.sending),
                ],
              ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({required this.controller, required this.onSend, required this.enabled});

  final TextEditingController controller;
  final VoidCallback onSend;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: FamaColors.outlineVariant.withValues(alpha: 0.4))),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: AppStrings.tr(context, 'Describe the problem...'),
                filled: true,
                fillColor: FamaColors.surfaceContainerLow,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: enabled ? onSend : null,
            style: IconButton.styleFrom(backgroundColor: FamaColors.primary),
            icon: const Icon(Icons.send, color: FamaColors.onPrimary, size: 20),
          ),
        ],
      ),
    );
  }
}

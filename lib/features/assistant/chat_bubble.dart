import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/chat_message.dart';
import 'action_draft_card.dart';
import 'assistant_chat_provider.dart';
import 'provider_recommendation_card.dart';
import 'recommended_product_card.dart';

class ChatBubble extends StatelessWidget {
  const ChatBubble({
    super.key,
    required this.message,
    required this.messageIndex,
    required this.isLastMessage,
    required this.originalProblem,
  });

  final ChatMessage message;
  final int messageIndex;
  final bool isLastMessage;
  final String originalProblem;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == ChatRole.user;
    final chat = context.watch<AssistantChatProvider>();

    final bubbleColor = message.isError
        ? FamaColors.error.withValues(alpha: 0.1)
        : isUser
            ? FamaColors.primary
            : FamaColors.surfaceContainerLow;

    final textColor = message.isError
        ? FamaColors.error
        : isUser
            ? FamaColors.onPrimary
            : FamaColors.onBackground;

    final maxCardWidth = MediaQuery.of(context).size.width * 0.88;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isUser ? 16 : 4),
                bottomRight: Radius.circular(isUser ? 4 : 16),
              ),
            ),
            child: Text(message.text, style: TextStyle(color: textColor, height: 1.35)),
          ),
          if (message.providers.isNotEmpty)
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxCardWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...message.providers.map((p) => ProviderRecommendationCard(
                        provider: p,
                        busy: chat.submittingRequest,
                        onRequest: () => chat.prepareRequestForProvider(p.workerId),
                      )),
                  OutlinedButton.icon(
                    onPressed: chat.submittingRequest
                        ? null
                        : () => chat.prepareGeneralRequest(),
                    icon: const Icon(Icons.tune, size: 16),
                    label: const Text('Let FAMA find the best available specialist'),
                  ),
                ],
              ),
            ),
          if (message.products.isNotEmpty)
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxCardWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: message.products
                    .map((p) => RecommendedProductCard(
                          product: p,
                          busy: chat.submittingRequest,
                          onOrder: () => chat.prepareOrderForProduct(p),
                        ))
                    .toList(),
              ),
            ),
          if (message.draft != null)
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxCardWidth),
              child: ActionDraftCard(
                draft: message.draft!,
                confirmed: message.draftConfirmed,
                confirmMessage: message.confirmMessage,
                busy: chat.submittingRequest,
                onConfirm: () => chat.confirmDraft(messageIndex),
              ),
            ),
        ],
      ),
    );
  }
}

/// Three-dot "assistant is typing" indicator, shown while a request is in flight.
class TypingBubble extends StatelessWidget {
  const TypingBubble({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: const BoxDecoration(
          color: FamaColors.surfaceContainerLow,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
        ),
        child: const SizedBox(
          width: 24,
          height: 12,
          child: Center(
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
      ),
    );
  }
}

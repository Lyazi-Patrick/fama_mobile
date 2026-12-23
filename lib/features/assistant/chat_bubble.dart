import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/chat_message.dart';
import '../service_requests/service_requests_screen.dart';
import 'assistant_chat_provider.dart';
import 'provider_recommendation_card.dart';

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

    final showSubmitFallback = !isUser &&
        !message.isError &&
        (message.concluded || (isLastMessage && messageIndex > 0 && originalProblem.isNotEmpty));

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
              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
              child: Column(
                children: message.providers
                    .map((p) => ProviderRecommendationCard(
                          provider: p,
                          description: chat.buildRequestDescription(),
                        ))
                    .toList(),
              ),
            ),
          if (showSubmitFallback && message.requestSent)
            Container(
              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
              margin: const EdgeInsets.only(top: 6, bottom: 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.check_circle, size: 16, color: FamaColors.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          message.assignedWorker != null
                              ? '${AppStrings.tr(context, 'Auto-dispatched to')} ${message.assignedWorker}!'
                              : AppStrings.tr(context, 'Request sent to FAMA Admin!'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: FamaColors.primaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ServiceRequestsScreen()),
                    ),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.arrow_forward, size: 15),
                    label: Text(
                      AppStrings.tr(context, 'View My Requests'),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            )
          else if (showSubmitFallback && message.providers.isEmpty)
            Container(
              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
              margin: const EdgeInsets.only(top: 6, bottom: 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.6)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Ready for a specialist? Submit your request to be matched automatically or reviewed by FAMA Admin.',
                    style: TextStyle(fontSize: 12, color: FamaColors.outline),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: chat.submittingRequest
                        ? null
                        : () => context.read<AssistantChatProvider>().submitGeneralRequest(messageIndex),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: FamaColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(40),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                    child: Text(
                      chat.submittingRequest ? 'Submitting...' : AppStrings.tr(context, 'Submit Service Request'),
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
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

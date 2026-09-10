import 'package:flutter/material.dart';
import '../../core/theme/fama_theme.dart';
import 'assistant_chat_screen.dart';

/// Persistent floating entry point to the RAG assistant, bottom-right of
/// the screen -- same placement/pattern as the Meta AI bubble in WhatsApp.
/// Lives once in HomeShell's body Stack so it floats above every tab.
class AssistantBubble extends StatelessWidget {
  const AssistantBubble({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      right: 16,
      bottom: 16,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AssistantChatScreen()),
          ),
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: FamaColors.primary,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(Icons.eco, color: FamaColors.onPrimary, size: 26),
          ),
        ),
      ),
    );
  }
}

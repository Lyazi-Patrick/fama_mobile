import 'package:flutter/material.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/chat_message.dart';

/// Human-in-the-loop confirmation card. The only place a real service request
/// or depot order is committed on mobile.
class ActionDraftCard extends StatelessWidget {
  const ActionDraftCard({
    super.key,
    required this.draft,
    required this.confirmed,
    required this.confirmMessage,
    required this.busy,
    required this.onConfirm,
  });

  final ActionDraft draft;
  final bool confirmed;
  final String? confirmMessage;
  final bool busy;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            draft.heading,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: FamaColors.primaryContainer),
          ),
          const SizedBox(height: 8),
          _row('Details', draft.task),
          _row('Area', draft.area),
          _row('Price', draft.pricing),
          const SizedBox(height: 4),
          Text(draft.privacy, style: const TextStyle(fontSize: 12, color: FamaColors.primary)),
          const SizedBox(height: 10),
          if (confirmed)
            Row(
              children: [
                const Icon(Icons.check_circle, size: 18, color: FamaColors.primaryContainer),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    confirmMessage ?? 'Confirmed and sent through FAMA.',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: FamaColors.primaryContainer),
                  ),
                ),
              ],
            )
          else if (draft.eligible)
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: busy ? null : onConfirm,
                style: FilledButton.styleFrom(backgroundColor: FamaColors.primary),
                child: Text(busy ? 'Sending...' : 'Confirm & Send'),
              ),
            )
          else
            const Text(
              'That specialist is no longer available for new requests. Ask FAMA to match someone else.',
              style: TextStyle(fontSize: 12, color: Color(0xFFB45309)),
            ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: RichText(
          text: TextSpan(
            style: const TextStyle(fontSize: 12, color: Color(0xFF166534), height: 1.4),
            children: [
              TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.w700)),
              TextSpan(text: value),
            ],
          ),
        ),
      );
}

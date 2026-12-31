import 'package:flutter/material.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/chat_message.dart';

/// Real specialist card from `search_specialists`. Tapping Request prepares a
/// server-side draft; nothing is sent until the farmer taps Confirm.
class ProviderRecommendationCard extends StatelessWidget {
  const ProviderRecommendationCard({
    super.key,
    required this.provider,
    required this.onRequest,
    this.busy = false,
  });

  final RecommendedProvider provider;
  final VoidCallback onRequest;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final p = provider;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: FamaColors.primaryContainer,
                child: Text(
                  p.name.isNotEmpty ? p.name[0].toUpperCase() : '?',
                  style: const TextStyle(color: FamaColors.onPrimaryContainer, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    if (p.specializations.isNotEmpty)
                      Text(
                        p.specializations.join(', '),
                        style: TextStyle(fontSize: 12, color: FamaColors.onBackground.withValues(alpha: 0.6)),
                      ),
                  ],
                ),
              ),
              if (p.distanceKm != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: FamaColors.secondaryContainer.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${p.distanceKm!.toStringAsFixed(1)} km',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: FamaColors.secondary),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            p.rating != null
                ? '★ ${p.rating!.toStringAsFixed(1)} (${p.ratingCount} reviews) · ${p.completedJobs} jobs completed'
                : 'Verified specialist — no ratings yet${p.completedJobs > 0 ? ' · ${p.completedJobs} jobs completed' : ''}',
            style: TextStyle(fontSize: 11, color: FamaColors.onBackground.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: busy ? null : onRequest,
              child: Text(busy ? 'Preparing...' : 'Request ${p.name}'),
            ),
          ),
        ],
      ),
    );
  }
}

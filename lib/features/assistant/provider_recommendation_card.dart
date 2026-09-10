import 'package:flutter/material.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/chat_message.dart';
import '../../services/service_request_api_service.dart';

/// Shown inside an assistant message once it concludes with
/// recommendations. Tapping "Request this specialist" creates a
/// ServiceRequest -- same admin-mediated flow as the rest of the app uses,
/// not a direct contact channel (see provider_service.dart / launcher.dart
/// for why direct contact was intentionally removed elsewhere).
class ProviderRecommendationCard extends StatefulWidget {
  const ProviderRecommendationCard({
    super.key,
    required this.provider,
    required this.description,
  });

  final RecommendedProvider provider;
  final String description;

  @override
  State<ProviderRecommendationCard> createState() => _ProviderRecommendationCardState();
}

class _ProviderRecommendationCardState extends State<ProviderRecommendationCard> {
  final _service = ServiceRequestApiService();
  bool _requesting = false;
  bool _requested = false;
  String? _error;

  Future<void> _request() async {
    setState(() {
      _requesting = true;
      _error = null;
    });
    try {
      await _service.create(
        extensionWorkerId: widget.provider.workerId,
        description: widget.description.isNotEmpty
            ? widget.description
            : 'Connection requested via Ask FAMA assistant',
      );
      if (mounted) setState(() => _requested = true);
    } catch (e) {
      if (mounted) setState(() => _error = "Couldn't send the request. Try again.");
    } finally {
      if (mounted) setState(() => _requesting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.provider;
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
                    if (p.specialization != null)
                      Text(
                        p.specialization!,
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
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: _requested
                ? OutlinedButton.icon(
                    onPressed: null,
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Requested'),
                  )
                : FilledButton(
                    onPressed: _requesting ? null : _request,
                    child: _requesting
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Request this specialist'),
                  ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 4),
            Text(_error!, style: const TextStyle(color: FamaColors.error, fontSize: 12)),
          ],
        ],
      ),
    );
  }
}

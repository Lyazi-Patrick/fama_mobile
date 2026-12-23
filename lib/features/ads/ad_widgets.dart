import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/network/asset_url.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/ad.dart';
import '../../services/ad_service.dart';

class AdPaymentBadge extends StatelessWidget {
  const AdPaymentBadge({super.key, required this.ad, this.compact = false});

  final AdItem ad;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final settled = ad.isPaymentSettled;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: settled
            ? const Color(0xFF059669).withValues(alpha: 0.12)
            : const Color(0xFFD97706).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        ad.paymentStatusLabel,
        style: TextStyle(
          color: settled ? const Color(0xFF047857) : const Color(0xFFB45309),
          fontSize: compact ? 9 : 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class AdStatusBadge extends StatelessWidget {
  const AdStatusBadge(
      {super.key,
      required this.status,
      this.compact = false,
      this.needsReview = false});

  final String status;
  final bool compact;
  final bool needsReview;

  @override
  Widget build(BuildContext context) {
    final isNeedsReview = needsReview && status == 'pending';
    final color = status == 'approved'
        ? const Color(0xFF059669)
        : status == 'rejected'
            ? const Color(0xFFDC2626)
            : isNeedsReview
                ? const Color(0xFF0C6655)
                : const Color(0xFFFE932C);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isNeedsReview
            ? 'Needs review'
            : switch (status) {
                'approved' => 'Approved',
                'rejected' => 'Rejected',
                _ => 'Pending',
              },
        style: TextStyle(
          color: Colors.white,
          fontSize: compact ? 9 : 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

Future<void> showAdDetail(BuildContext context, AdItem ad,
    {bool recordClick = false}) async {
  if (recordClick) {
    try {
      await AdService().recordClick(ad.id);
    } catch (_) {
      // Click tracking is best-effort; the detail view should still open.
    }
  }
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.82,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) => SingleChildScrollView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: FamaColors.secondaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'PROMOTED ON FAMA',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: FamaColors.onSecondaryContainer,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                const Spacer(),
                AdStatusBadge(status: ad.status, needsReview: ad.needsReview),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                AdPaymentBadge(ad: ad),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${ad.formattedPrice} · 30 days',
                    style: const TextStyle(
                        fontSize: 10, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (ad.imagePath != null && ad.imagePath!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: double.infinity,
                  color: const Color(0xFFF8FAFC),
                  child: CachedNetworkImage(
                    imageUrl: storageUrl(ad.imagePath!) ?? '',
                    fit: BoxFit.contain,
                    placeholder: (_, __) => const SizedBox(
                      height: 220,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      height: 180,
                      color: const Color(0xFFF1F5F9),
                      child: const Icon(Icons.image_not_supported_outlined),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 14),
            Text(
              ad.displayTitle,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, height: 1.2),
            ),
            const SizedBox(height: 6),
            Text(
              '${ad.formattedDate}${ad.formattedTime.isNotEmpty ? ' · ${ad.formattedTime}' : ''}',
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            Text(
              ad.description,
              style: const TextStyle(
                  fontSize: 14, height: 1.6, color: Color(0xFF374151)),
            ),
            if (ad.reviewReason != null &&
                ad.reviewReason!.trim().isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Text(
                  'Reason: ${ad.reviewReason}',
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFF991B1B), height: 1.4),
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () async {
                  final url = ad.destinationUrl?.trim() ?? '';
                  // FAMA-managed destinations are internal app routes; closing
                  // the sheet returns the user to the FAMA browse screens.
                  if (url.startsWith('https://')) {
                    final uri = Uri.tryParse(url);
                    if (uri != null && await canLaunchUrl(uri)) {
                      await launchUrl(uri,
                          mode: LaunchMode.externalApplication);
                      return;
                    }
                  }
                  if (context.mounted) Navigator.of(context).pop();
                },
                icon: const Icon(Icons.storefront_outlined),
                label: Text(ad.ctaText?.trim().isNotEmpty == true
                    ? ad.ctaText!.trim()
                    : 'Continue on FAMA'),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Sponsored content. Advertisers are responsible for the offer. FAMA never shares phone or WhatsApp contacts.',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
      ),
    ),
  );
}

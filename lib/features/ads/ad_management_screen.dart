import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/network/asset_url.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/ad.dart';
import '../../services/ad_service.dart';
import '../shared/section_page_header.dart';
import 'ad_widgets.dart';
import 'my_ads_screen.dart';
import 'submit_ad_screen.dart';

/// Dealer/worker "Ad Management" dashboard, mirroring
/// resources/views/ads/partials/dashboard-content.blade.php.
class AdManagementScreen extends StatefulWidget {
  const AdManagementScreen({super.key, this.titleKey = 'Ad Management'});

  final String titleKey;

  @override
  State<AdManagementScreen> createState() => _AdManagementScreenState();
}

class _AdManagementScreenState extends State<AdManagementScreen> {
  final _service = AdService();
  late Future<List<AdItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchMyAds();
  }

  void _reload() => setState(() => _future = _service.fetchMyAds());

  Future<void> _createAd() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const SubmitAdScreen()),
    );
    if (created == true) _reload();
  }

  Future<void> _manageAds() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const MyAdsScreen()),
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.tr(context, widget.titleKey))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createAd,
        backgroundColor: const Color(0xFFFE932C),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_circle_outline),
        label: const Text('Create New Ad'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: FutureBuilder<List<AdItem>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ListView(
                children: [
                  const SizedBox(height: 80),
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Could not load your ads: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              );
            }

            final ads = snapshot.data ?? const <AdItem>[];
            final total = ads.length;
            final approved = ads.where((a) => a.isApproved).length;
            final pending = ads.where((a) => a.isPending).length;
            final rejected = ads.where((a) => a.isRejected).length;
            final approvalRate = total == 0 ? 0.0 : (approved / total) * 100;
            final rejectionRate = total == 0 ? 0.0 : (rejected / total) * 100;
            final recent = ads.take(5).toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                _buildHeader(),
                const SizedBox(height: 14),
                _buildKpis(total, approvalRate, pending, rejectionRate),
                const SizedBox(height: 18),
                _buildSectionTitle('Recent Advertisements', 'View all', _manageAds),
                const SizedBox(height: 10),
                if (recent.isEmpty)
                  const _NoAds()
                else
                  ...recent.map(
                    (ad) => _RecentAdCard(
                      ad: ad,
                      onPreview: () => showAdDetail(context, ad),
                    ),
                  ),
                const SizedBox(height: 18),
                _buildTrends(ads),
                const SizedBox(height: 18),
                _buildTips(),
                const SizedBox(height: 18),
                _buildQuickActions(),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const SectionPageHeader(
      eyebrow: 'Dashboard • Ad Management',
      icon: Icons.campaign_outlined,
      title: 'Ad Management',
      subtitle: 'Track your advertising requests and reach farmers across FAMA.',
    );
  }

  Widget _buildKpis(int total, double approval, int pending, double rejection) {
    final cards = [
      _Kpi(label: 'TOTAL ADS', value: '$total', caption: 'Lifetime submissions', icon: Icons.campaign_outlined, color: FamaColors.primary),
      _Kpi(label: 'APPROVAL RATE', value: '${approval.toStringAsFixed(1)}%', caption: 'Approved ads', icon: Icons.check_circle_outline, color: const Color(0xFF059669)),
      _Kpi(label: 'PENDING ADS', value: '$pending', caption: 'Awaiting review', icon: Icons.schedule_outlined, color: const Color(0xFFD97706)),
      _Kpi(label: 'REJECTION RATE', value: '${rejection.toStringAsFixed(1)}%', caption: 'Needs attention', icon: Icons.cancel_outlined, color: const Color(0xFFDC2626)),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.75,
      children: cards.map((c) => _KpiCard(kpi: c)).toList(),
    );
  }

  Widget _buildSectionTitle(String title, String action, VoidCallback onAction) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        TextButton(onPressed: onAction, child: Text(action)),
      ],
    );
  }

  Widget _buildTrends(List<AdItem> ads) {
    final now = DateTime.now();
    final months = <DateTime>[];
    for (var i = 5; i >= 0; i--) {
      months.add(DateTime(now.year, now.month - i));
    }
    final counts = months.map((month) {
      return ads.where(
        (a) => a.createdAt != null &&
            a.createdAt!.year == month.year &&
            a.createdAt!.month == month.month,
      ).length;
    }).toList();
    final max = counts.isEmpty ? 1 : counts.reduce((a, b) => a > b ? a : b);
    if (max == 0) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Monthly Trends',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Advertisement submissions over the last 6 months',
            style: TextStyle(fontSize: 11, color: Colors.grey),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 110,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(months.length, (i) {
                final height = 8 + (counts[i] / max) * 70;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text('${counts[i]}', style: const TextStyle(fontSize: 9, color: Colors.grey)),
                        const SizedBox(height: 3),
                        Container(
                          height: height,
                          decoration: BoxDecoration(
                            color: FamaColors.primary.withValues(alpha: 0.75),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _monthLabel(months[i].month),
                          style: const TextStyle(fontSize: 9, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTips() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFE082)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tips for Better Ads',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF78350F)),
          ),
          SizedBox(height: 8),
          Text('• Use a clear, well-lit poster with your product in focus.', style: TextStyle(fontSize: 11, color: Color(0xFF92400E))),
          SizedBox(height: 4),
          Text('• Keep the description short and mention your district.', style: TextStyle(fontSize: 11, color: Color(0xFF92400E))),
          SizedBox(height: 4),
          Text('• Approved ads rotate on the marketplace and services screens.', style: TextStyle(fontSize: 11, color: Color(0xFF92400E))),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _createAd,
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('Create New Ad'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFE932C),
              minimumSize: const Size.fromHeight(44),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _manageAds,
            icon: const Icon(Icons.list_alt_outlined),
            label: const Text('Manage All Ads'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }

  static String _monthLabel(int month) {
    const labels = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return labels[(month - 1).clamp(0, 11)];
  }
}

class _Kpi {
  const _Kpi({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final Color color;
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.kpi});

  final _Kpi kpi;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(kpi.label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Colors.grey)),
                const SizedBox(height: 4),
                Text(kpi.value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                Text(kpi.caption, style: const TextStyle(fontSize: 9, color: Colors.grey)),
              ],
            ),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: kpi.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(9)),
            child: Icon(kpi.icon, color: kpi.color, size: 17),
          ),
        ],
      ),
    );
  }
}

class _RecentAdCard extends StatelessWidget {
  const _RecentAdCard({required this.ad, required this.onPreview});

  final AdItem ad;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    final url = (ad.imagePath != null && ad.imagePath!.isNotEmpty)
        ? storageUrl(ad.imagePath!)
        : null;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 58,
              height: 58,
              child: url != null
                  ? CachedNetworkImage(
                      imageUrl: url,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(color: const Color(0xFFF1F5F9)),
                    )
                  : Container(
                      color: const Color(0xFFF1F5F9),
                      child: const Icon(Icons.image_outlined, color: Colors.grey),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ad.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Text(
                      ad.formattedDate,
                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                    ),
                    const SizedBox(width: 8),
                    Flexible(child: AdStatusBadge(ad: ad, compact: true)),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Preview',
            onPressed: onPreview,
            icon: const Icon(Icons.visibility_outlined, size: 19, color: FamaColors.primary),
          ),
        ],
      ),
    );
  }
}

class _NoAds extends StatelessWidget {
  const _NoAds();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: const Column(
        children: [
          Icon(Icons.campaign_outlined, size: 36, color: Colors.grey),
          SizedBox(height: 10),
          Text('No advertisements yet', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          SizedBox(height: 6),
          Text(
            'Submit your first ad to reach farmers and promote your products.',
            style: TextStyle(fontSize: 11, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

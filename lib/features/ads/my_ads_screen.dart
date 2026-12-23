import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/network/asset_url.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/ad.dart';
import '../../services/ad_service.dart';
import '../shared/section_page_header.dart';
import 'ad_widgets.dart';
import 'submit_ad_screen.dart';

/// Website ads/manage.blade.php parity: status/date/sort/search filters,
/// advertisement cards with status badges, preview and withdraw actions.
class MyAdsScreen extends StatefulWidget {
  const MyAdsScreen({super.key});

  @override
  State<MyAdsScreen> createState() => _MyAdsScreenState();
}

class _MyAdsScreenState extends State<MyAdsScreen> {
  final _service = AdService();
  final _searchController = TextEditingController();
  late Future<List<AdItem>> _future;
  String _status = '';
  String _date = '';
  String _sort = 'latest';

  @override
  void initState() {
    super.initState();
    _future = _service.fetchMyAds();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _reload() => setState(() => _future = _service.fetchMyAds());

  void _reset() {
    _searchController.clear();
    setState(() {
      _status = '';
      _date = '';
      _sort = 'latest';
    });
  }

  bool _matchesDate(AdItem ad) {
    final date = ad.createdAt;
    if (date == null) return _date.isEmpty;
    final now = DateTime.now();
    switch (_date) {
      case 'today':
        return date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;
      case 'week':
        final start = now.subtract(Duration(days: now.weekday - 1));
        return date.isAfter(DateTime(start.year, start.month, start.day));
      case 'month':
        return date.year == now.year && date.month == now.month;
      case 'year':
        return date.year == now.year;
      default:
        return true;
    }
  }

  List<AdItem> _filter(List<AdItem> ads) {
    final query = _searchController.text.trim().toLowerCase();
    var result = ads.where((ad) {
      final statusOk = switch (_status) {
        '' => true,
        'needs_review' => ad.isPending && ad.needsReview,
        'awaiting_payment' => ad.isAwaitingPayment,
        _ => ad.status == _status,
      };
      final searchOk = query.isEmpty ||
          ad.displayTitle.toLowerCase().contains(query) ||
          ad.description.toLowerCase().contains(query);
      return statusOk && searchOk && _matchesDate(ad);
    }).toList();

    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    switch (_sort) {
      case 'oldest':
        result.sort(
            (a, b) => (a.createdAt ?? epoch).compareTo(b.createdAt ?? epoch));
        break;
      case 'status':
        result.sort((a, b) => a.status.compareTo(b.status));
        break;
      default:
        result.sort(
            (a, b) => (b.createdAt ?? epoch).compareTo(a.createdAt ?? epoch));
    }
    return result;
  }

  Future<void> _cancel(AdItem ad) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this advertisement?'),
        content: const Text(
          'The advert and its poster will be removed permanently. Paid campaigns are non-refundable.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete ad',
                style: TextStyle(color: FamaColors.error)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _service.deleteAd(ad.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Advertisement deleted. Paid campaigns are non-refundable.')),
      );
      _reload();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not delete the advert. Please try again.')),
      );
    }
  }

  Future<void> _createAd() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const SubmitAdScreen()),
    );
    if (created == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Advertisements'),
        actions: [
          IconButton(
            tooltip: 'Create New Ad',
            onPressed: _createAd,
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createAd,
        backgroundColor: const Color(0xFFFE932C),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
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
                      'Could not load your advertisements: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              );
            }

            final ads = snapshot.data ?? const <AdItem>[];
            final filtered = _filter(ads);
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                _buildHeader(),
                const SizedBox(height: 14),
                _buildFilters(),
                const SizedBox(height: 14),
                if (filtered.isEmpty)
                  const _NoAdsCard()
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth > 620 ? 2 : 1;
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          mainAxisExtent: 330,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, i) => _AdCard(
                          ad: filtered[i],
                          onPreview: () => showAdDetail(context, filtered[i]),
                          onCancel: () => _cancel(filtered[i]),
                        ),
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const SectionPageHeader(
      eyebrow: 'Dashboard • My Advertisements',
      icon: Icons.campaign_outlined,
      title: 'My Advertisements',
      subtitle:
          'Track, filter, preview, or delete your paid advertisement campaigns.',
    );
  }

  Widget _buildFilters() {
    final fieldDecoration = InputDecoration(
      labelText: '',
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide:
            BorderSide(color: FamaColors.outlineVariant.withValues(alpha: 0.5)),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Status',
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade600)),
          const SizedBox(height: 4),
          DropdownButtonFormField<String>(
            initialValue: _status,
            decoration: fieldDecoration,
            items: const [
              DropdownMenuItem(value: '', child: Text('All Statuses')),
              DropdownMenuItem(
                  value: 'awaiting_payment', child: Text('Awaiting payment')),
              DropdownMenuItem(value: 'pending', child: Text('Pending')),
              DropdownMenuItem(
                  value: 'needs_review', child: Text('Needs review')),
              DropdownMenuItem(value: 'approved', child: Text('Approved')),
              DropdownMenuItem(value: 'rejected', child: Text('Rejected')),
            ],
            onChanged: (value) => setState(() => _status = value ?? ''),
          ),
          const SizedBox(height: 10),
          Text('Date Range',
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade600)),
          const SizedBox(height: 4),
          DropdownButtonFormField<String>(
            initialValue: _date,
            decoration: fieldDecoration,
            items: const [
              DropdownMenuItem(value: '', child: Text('All Time')),
              DropdownMenuItem(value: 'today', child: Text('Today')),
              DropdownMenuItem(value: 'week', child: Text('This Week')),
              DropdownMenuItem(value: 'month', child: Text('This Month')),
              DropdownMenuItem(value: 'year', child: Text('This Year')),
            ],
            onChanged: (value) => setState(() => _date = value ?? ''),
          ),
          const SizedBox(height: 10),
          Text('Sort By',
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade600)),
          const SizedBox(height: 4),
          DropdownButtonFormField<String>(
            initialValue: _sort,
            decoration: fieldDecoration,
            items: const [
              DropdownMenuItem(value: 'latest', child: Text('Latest First')),
              DropdownMenuItem(value: 'oldest', child: Text('Oldest First')),
              DropdownMenuItem(value: 'status', child: Text('By Status')),
            ],
            onChanged: (value) => setState(() => _sort = value ?? 'latest'),
          ),
          const SizedBox(height: 10),
          Text('Search',
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade600)),
          const SizedBox(height: 4),
          TextField(
            controller: _searchController,
            onSubmitted: (_) => setState(() {}),
            decoration: fieldDecoration.copyWith(
              hintText: 'Search titles or descriptions...',
              prefixIcon: const Icon(Icons.search, size: 18),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: () => setState(() {}),
                  style: FilledButton.styleFrom(
                    backgroundColor: FamaColors.primary,
                    minimumSize: const Size.fromHeight(42),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Apply'),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: _reset,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(42),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Reset'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdCard extends StatelessWidget {
  const _AdCard({
    required this.ad,
    required this.onPreview,
    required this.onCancel,
  });

  final AdItem ad;
  final VoidCallback onPreview;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final url = (ad.imagePath != null && ad.imagePath!.isNotEmpty)
        ? storageUrl(ad.imagePath!)
        : null;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              SizedBox(
                width: double.infinity,
                height: 140,
                child: Container(
                  color: const Color(0xFFF1F5F9),
                  child: url != null
                      ? CachedNetworkImage(
                          imageUrl: url,
                          fit: BoxFit.contain,
                          errorWidget: (_, __, ___) => _placeholder(),
                        )
                      : _placeholder(),
                ),
              ),
              Positioned(
                top: 10,
                left: 10,
                child: AdStatusBadge(
                  status: ad.status,
                  needsReview: ad.needsReview,
                  compact: true,
                ),
              ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ad.displayTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700, height: 1.3),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ad.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, height: 1.35),
                  ),
                  if (ad.isRejected &&
                      ad.reviewReason != null &&
                      ad.reviewReason!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Reason: ${ad.reviewReason}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 10, color: FamaColors.error),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      AdPaymentBadge(ad: ad, compact: true),
                      Text(
                        '${ad.formattedPrice} · 30 days',
                        style:
                            const TextStyle(fontSize: 10, color: Colors.grey),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Submitted ${ad.formattedDate}${ad.wasUpdated ? ' · Updated' : ''}',
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onPreview,
                          icon: const Icon(Icons.visibility_outlined,
                              size: 15, color: FamaColors.primary),
                          label: const Text('View Details'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(38),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onCancel,
                          icon: const Icon(Icons.delete_outline,
                              size: 15, color: FamaColors.error),
                          label: const Text('Delete'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: FamaColors.error,
                            minimumSize: const Size.fromHeight(38),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFFF1F5F9),
      child: const Icon(Icons.image_outlined, size: 40, color: Colors.grey),
    );
  }
}

class _NoAdsCard extends StatelessWidget {
  const _NoAdsCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: const Column(
        children: [
          Icon(Icons.campaign_outlined, size: 44, color: Colors.grey),
          SizedBox(height: 12),
          Text('No advertisements yet',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          SizedBox(height: 6),
          Text(
            'Submit your first ad to reach farmers and promote your products.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

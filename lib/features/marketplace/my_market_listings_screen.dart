import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/widgets/fama_toast.dart';
import '../../core/network/asset_url.dart';
import '../../core/network/fama_web.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/marketplace.dart';
import '../../models/marketplace_categories.dart';
import '../../services/marketplace_service.dart';
import '../auth/auth_provider.dart';
import '../shared/section_page_header.dart';
import 'market_listing_detail_screen.dart';
import 'market_listing_form_screen.dart';

/// Seller-facing "My Market Listings" page, mirroring resources/views/market/index.blade.php.
///
/// Listings are grouped by type with website status labels, review outcomes
/// and the same View / Edit / Delete footer actions. Editing is opened on the
/// website because the API currently exposes create and delete only.
class MyMarketListingsScreen extends StatefulWidget {
  const MyMarketListingsScreen({super.key, this.titleKey = 'My Market Listings'});

  final String titleKey;

  @override
  State<MyMarketListingsScreen> createState() => _MyMarketListingsScreenState();
}

class _MyMarketListingsScreenState extends State<MyMarketListingsScreen> {
  final _service = MarketplaceService();
  late Future<List<MarketListingItem>> _future;

  static const _typeOrder = ['product', 'service', 'agricultural_input'];
  static const _sectionLabels = {
    'product': 'Products',
    'service': 'Services',
    'agricultural_input': 'Agricultural Inputs',
  };

  @override
  void initState() {
    super.initState();
    _future = _service.fetchMyMarketListings();
  }

  void _reload() => setState(() => _future = _service.fetchMyMarketListings());

  Set<String> _createTypes(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final types = <String>{};
    if (user?.isFarmer ?? false) types.add('product');
    if (user?.isExtensionWorker ?? false) types.add('service');
    // Input dealers manage products from My Outlets / Inventory & Stock.
    return types;
  }

  Future<void> _newListing(Set<String> types) async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MarketListingFormScreen(
          allowedTypes: types,
          titleKey: 'Add Listing',
        ),
      ),
    );
    if (created == true) _reload();
  }

  Future<void> _delete(MarketListingItem listing) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this listing?'),
        content: Text('"${listing.title}" will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete', style: TextStyle(color: FamaColors.error)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _service.deleteMarketListing(listing.id);
      if (mounted) {
        showFamaToast(context, 'Listing deleted from your account and the marketplace.');
      }
      _reload();
    } catch (_) {
      if (mounted) {
        showFamaToast(context, 'Could not delete this listing. Please try again.', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final createTypes = _createTypes(context);
    final isDealer = context.watch<AuthProvider>().user?.isDealer ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.tr(context, widget.titleKey)),
        actions: [
          IconButton(
            tooltip: 'Add New Listing',
            onPressed: createTypes.isEmpty ? null : () => _newListing(createTypes),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      floatingActionButton: createTypes.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _newListing(createTypes),
              icon: const Icon(Icons.add),
              label: const Text('Add New Listing'),
            ),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: FutureBuilder<List<MarketListingItem>>(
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
                      'Could not load your listings: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              );
            }

            final listings = snapshot.data ?? const <MarketListingItem>[];
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                _buildHeader(),
                if (isDealer) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFED7AA)),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline, size: 18, color: Color(0xFF9A3412)),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'New input products are added through My Outlets. Delete older standalone listings here to remove them from your account.',
                            style: TextStyle(fontSize: 12, color: Color(0xFF9A3412)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                if (listings.isEmpty)
                  _buildEmpty(createTypes.isNotEmpty ? () => _newListing(createTypes) : null)
                else
                  ..._typeOrder.expand((type) {
                    final group = listings.where((l) => l.type == type).toList();
                    if (group.isEmpty) return <Widget>[];
                    return [
                      _buildSectionHeader(type, group.length),
                      const SizedBox(height: 10),
                      ...group.map(
                        (listing) => _ListingCard(
                          listing: listing,
                          canEdit: !(isDealer && listing.type == 'agricultural_input'),
                          onView: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => MarketListingDetailScreen(
                                listingId: listing.id,
                                initial: listing,
                              ),
                            ),
                          ),
                          onEdit: () => FamaWeb.open('market/edit/${listing.id}'),
                          onDelete: () => _delete(listing),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ];
                  }),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const SectionPageHeader(
      eyebrow: 'Dashboard • My Market Listings',
      icon: Icons.storefront_outlined,
      title: 'My Market Listings',
      subtitle:
          'Manage your agricultural produce, extension services, and farm input listings on FAMA.',
    );
  }

  Widget _buildSectionHeader(String type, int count) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: const BoxDecoration(color: FamaColors.primary, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Text(
          _sectionLabels[type] ?? type,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
        ),
        const SizedBox(width: 8),
        Chip(
          label: Text('$count'),
          visualDensity: VisualDensity.compact,
          backgroundColor: const Color(0xFFF1F5F9),
          side: BorderSide.none,
        ),
      ],
    );
  }

  Widget _buildEmpty(VoidCallback? onAdd) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: FamaColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.storefront_outlined, size: 32, color: FamaColors.primary),
          ),
          const SizedBox(height: 16),
          const Text(
            "You haven't listed anything yet",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Put your farm produce, services, or inputs in front of buyers across Uganda.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
          if (onAdd != null) ...[
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Create Your First Listing'),
            ),
          ],
        ],
      ),
    );
  }
}

class _ListingCard extends StatelessWidget {
  const _ListingCard({
    required this.listing,
    required this.canEdit,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  final MarketListingItem listing;
  final bool canEdit;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final imagePath = listing.firstImagePath;
    final imageUrl = imagePath != null ? storageUrl(imagePath) : null;
    final badgeColor = listing.status == 'published'
        ? const Color(0xFF059669)
        : listing.status == 'approved'
            ? const Color(0xFF3B82F6)
            : listing.status == 'rejected'
                ? const Color(0xFFDC2626)
                : const Color(0xFFF59E0B);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              SizedBox(
                width: double.infinity,
                height: 160,
                child: imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => _placeholder(),
                      )
                    : _placeholder(),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(color: badgeColor, borderRadius: BorderRadius.circular(20)),
                  child: Text(
                    listing.statusLabel,
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.title,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                if (listing.category != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    inputCategoryLabel(listing.category!) ?? listing.category!,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: FamaColors.primary),
                  ),
                ],
                if (listing.price != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'UGX ${listing.price!.toStringAsFixed(0)}${listing.unit != null ? ' / ${listing.unit}' : ''}',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: FamaColors.primary),
                  ),
                ],
                if (listing.description != null && listing.description!.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Text(
                    listing.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Colors.grey, height: 1.4),
                  ),
                ],
                if (listing.reviewSource == 'auto' && listing.status != 'rejected') ...[
                  const SizedBox(height: 8),
                  Text(
                    listing.status == 'published'
                        ? 'Passed automatic quality checks'
                        : 'Passed required checks — awaiting final publication',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: listing.status == 'published' ? const Color(0xFF047857) : const Color(0xFF1D4ED8),
                    ),
                  ),
                ],
                if (listing.status == 'rejected' && listing.rejectionReason != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Text(
                      '${listing.reviewSource == 'auto' ? 'Automatic check' : 'Moderator note'}: ${listing.rejectionReason}',
                      style: const TextStyle(fontSize: 10, color: Color(0xFFB91C1C)),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              border: Border(top: BorderSide(color: FamaColors.outlineVariant.withValues(alpha: 0.25))),
            ),
            child: Row(
              children: [
                if (listing.isPublished)
                  TextButton.icon(
                    onPressed: onView,
                    icon: const Icon(Icons.visibility_outlined, size: 15),
                    label: const Text('View', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(foregroundColor: const Color(0xFF334155)),
                  )
                else
                  const Row(
                    children: [
                      Icon(Icons.visibility_off_outlined, size: 15, color: Colors.grey),
                      SizedBox(width: 4),
                      Text('Not live', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    ],
                  ),
                const Spacer(),
                if (!listing.isPublished && canEdit)
                  TextButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 15),
                    label: const Text('Edit', style: TextStyle(fontSize: 12)),
                  ),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 15, color: FamaColors.error),
                  label: const Text('Delete', style: TextStyle(fontSize: 12, color: FamaColors.error)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFFF9FAFB),
      child: const Icon(Icons.hide_image_outlined, size: 44, color: Colors.grey),
    );
  }
}

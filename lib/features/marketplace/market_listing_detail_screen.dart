import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/network/asset_url.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/marketplace.dart';
import '../../models/marketplace_categories.dart';
import '../../services/marketplace_service.dart';

class MarketListingDetailScreen extends StatefulWidget {
  const MarketListingDetailScreen({super.key, required this.listingId, this.initial});

  final int listingId;
  final MarketListingItem? initial;

  @override
  State<MarketListingDetailScreen> createState() => _MarketListingDetailScreenState();
}

class _MarketListingDetailScreenState extends State<MarketListingDetailScreen> {
  final _service = MarketplaceService();
  late Future<MarketListingItem> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchMarketListing(widget.listingId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<MarketListingItem>(
        future: _future,
        initialData: widget.initial,
        builder: (context, snapshot) {
          final item = snapshot.data;
          if (item == null && snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (item == null) {
            return Center(child: Text('Could not load this listing: ${snapshot.error}'));
          }
          final imageUrl = storageUrl(item.firstImagePath);
          final location = [item.sellerDistrict, item.sellerSubcounty].whereType<String>().where((e) => e.isNotEmpty).join(', ');
          return Stack(children: [
            CustomScrollView(slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 260,
                backgroundColor: FamaColors.background,
                flexibleSpace: FlexibleSpaceBar(
                  background: imageUrl != null
                      ? CachedNetworkImage(imageUrl: imageUrl, fit: BoxFit.cover, errorWidget: (_, __, ___) => _placeholder())
                      : _placeholder(),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: FamaColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(999)),
                      child: Text(item.typeLabel.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: FamaColors.primary)),
                    ),
                    if (inputCategoryLabel(item.category) != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: FamaColors.secondaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          inputCategoryLabel(item.category)!,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: FamaColors.onSecondaryContainer,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(item.title, style: Theme.of(context).textTheme.headlineLarge),
                    const SizedBox(height: 8),
                    Text(
                      item.price != null ? 'UGX ${item.price!.toStringAsFixed(0)}${item.unit != null && item.unit!.isNotEmpty ? ' / ${item.unit}' : ''}' : 'Contact for price',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: FamaColors.primary),
                    ),
                    const SizedBox(height: 20),
                    Text('Description & Specifications', style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: FamaColors.surfaceContainerLow, borderRadius: BorderRadius.circular(16), border: Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.4))),
                      child: Text(item.description?.isNotEmpty == true ? item.description! : 'No description provided.', style: const TextStyle(height: 1.5)),
                    ),
                    const SizedBox(height: 20),
                    Text('Listed By', style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: FamaColors.surfaceContainerLow, borderRadius: BorderRadius.circular(16), border: Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.4))),
                      child: Row(children: [
                        CircleAvatar(backgroundColor: FamaColors.primary.withValues(alpha: 0.12), child: Text((item.sellerName ?? 'U').substring(0, 1).toUpperCase(), style: const TextStyle(color: FamaColors.primary, fontWeight: FontWeight.w700))),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(item.sellerName ?? 'Verified Farmer / Agro-Dealer', style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text(location.isNotEmpty ? location : 'Uganda', style: TextStyle(fontSize: 12, color: FamaColors.onBackground.withValues(alpha: 0.65))),
                        ])),
                      ]),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.4))),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Icon(Icons.shield_outlined, color: FamaColors.primary),
                        const SizedBox(width: 10),
                        Expanded(child: Text('FAMA Quality & Trust Guarantee: verify quality on delivery. For dispute assistance or escrow protection, contact the FAMA help desk.', style: TextStyle(fontSize: 12, color: FamaColors.onBackground.withValues(alpha: 0.72), height: 1.4))),
                      ]),
                    ),
                  ]),
                ),
              ),
            ]),
            Positioned(
              left: 0, right: 0, bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                decoration: BoxDecoration(color: FamaColors.background.withValues(alpha: 0.96), border: const Border(top: BorderSide(color: FamaColors.outlineVariant))),
                child: SafeArea(top: false, child: FilledButton.icon(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ordering through FAMA escrow is coming soon.'))),
                  icon: const Icon(Icons.lock_outline, size: 18),
                  label: const Text('Escrow Order'),
                )),
              ),
            ),
          ]);
        },
      ),
    );
  }

  Widget _placeholder() => Container(color: FamaColors.surfaceContainer, child: const Center(child: Icon(Icons.agriculture_outlined, size: 56, color: FamaColors.primary)));
}

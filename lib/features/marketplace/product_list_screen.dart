import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/network/asset_url.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/marketplace.dart';
import '../../models/marketplace_categories.dart';
import '../../services/marketplace_service.dart';
import '../auth/auth_provider.dart';
import '../shared/notification_bell.dart';
import 'featured_banner.dart';
import 'market_listing_detail_screen.dart';
import 'market_listing_form_screen.dart';
import 'my_market_listings_screen.dart';

/// Marketplace aligned to the website browse page.
/// Data source is GET /api/market-listings (MarketListing), the same source
/// used by web "Marketplace" listings created via Find Market.
///
/// [allowedTypes] constrains which listing categories are shown. This avoids a
/// role seeing categories it does not sell (e.g. an input dealer seeing
/// Extension & Vet Service, or an extension worker seeing farm inputs/produce).
/// When omitted, all marketplace categories are shown (farmer/buyer view).
class ProductListScreen extends StatefulWidget {
  const ProductListScreen({
    super.key,
    this.titleKey = 'Marketplace',
    this.allowedTypes,
  });

  final String titleKey;

  /// Allowed MarketListing.type values: product, agricultural_input, service.
  /// When null, the full public marketplace is shown.
  final Set<String>? allowedTypes;

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _MarketTab {
  const _MarketTab(this.id, this.label, this.icon, {this.types});
  final String id;
  final String label;
  final IconData icon;

  /// Which listing types belong to this tab. Null means "all visible types".
  final Set<String>? types;
}

class _ProductListScreenState extends State<ProductListScreen> {
  final _service = MarketplaceService();
  final _searchController = TextEditingController();
  late Future<List<MarketListingItem>> _future;
  String _selectedTab = 'all';
  String _selectedInputCategory = 'all';

  static const _allTabs = [
    _MarketTab('all', 'All Listings', Icons.storefront_outlined),
    _MarketTab('agricultural_input', 'Farm Inputs', Icons.inventory_2_outlined,
        types: {'agricultural_input'}),
    _MarketTab('product', 'Farm Produce', Icons.agriculture_outlined,
        types: {'product'}),
    _MarketTab('service', 'Extension & Vet Services', Icons.handshake_outlined,
        types: {'service'}),
  ];

  /// The signed-in user's listing creation permissions. Browsing the public
  /// marketplace stays open to farmers; only listing creation is role-scoped.
  Set<String> _createTypes(BuildContext context) {
    final explicit = widget.allowedTypes;
    if (explicit != null) return explicit;

    final user = context.watch<AuthProvider>().user;
    final types = <String>{};
    if (user?.isFarmer ?? false) types.add('product');
    if (user?.isExtensionWorker ?? false) types.add('service');
    if (user?.isDealer ?? false) types.add('agricultural_input');
    return types;
  }

  bool _showInputCategories(Set<String>? viewAllowed) {
    if (viewAllowed != null && !viewAllowed.contains('agricultural_input')) return false;
    final tab = _allTabs.firstWhere(
      (t) => t.id == _selectedTab,
      orElse: () => _allTabs.first,
    );
    return tab.types == null || tab.types!.contains('agricultural_input');
  }

  List<_MarketTab> _tabsFor(Set<String>? allowed) {
    if (allowed == null) return _allTabs;
    final tabs = _allTabs.where((tab) {
      if (tab.types == null) return true;
      return tab.types!.any(allowed.contains);
    }).toList();
    // A single category doesn't need tab chrome.
    return tabs.length <= 2 ? const [] : tabs;
  }

  @override
  void initState() {
    super.initState();
    _future = _service.fetchMarketListings();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() => _future = _service.fetchMarketListings(
          search: _searchController.text.trim(),
          category: _selectedInputCategory,
        ));
  }

  void _selectInputCategory(String value) {
    setState(() => _selectedInputCategory = value);
    _reload();
  }

  List<MarketListingItem> _visibleItems(List<MarketListingItem> items, Set<String>? allowed) {
    if (allowed == null) return items;
    return items.where((e) => allowed.contains(e.type)).toList();
  }

  List<MarketListingItem> _filtered(List<MarketListingItem> items, Set<String>? allowed) {
    var visible = _visibleItems(items, allowed);
    final tab = _allTabs.firstWhere(
      (t) => t.id == _selectedTab,
      orElse: () => _allTabs.first,
    );
    if (tab.types != null) {
      visible = visible.where((e) => tab.types!.contains(e.type)).toList();
    }

    final showInputCategories = tab.types == null ||
        tab.types!.contains('agricultural_input');
    if (showInputCategories && _selectedInputCategory != 'all') {
      visible = visible.where((e) => e.category == _selectedInputCategory).toList();
    }
    return visible;
  }

  @override
  Widget build(BuildContext context) {
    final viewAllowed = widget.allowedTypes;
    final createTypes = _createTypes(context);
    final tabs = _tabsFor(viewAllowed);
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.tr(context, widget.titleKey)),
        actions: [
          // The website's "Find Market" chooser links to "My Listings" in its
          // header. Keep the same shortcut here without adding a bottom tab.
          if (createTypes.isNotEmpty)
            IconButton(
              tooltip: 'My Market Listings',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const MyMarketListingsScreen(),
                ),
              ).then((_) => _reload()),
              icon: const Icon(Icons.list_alt_outlined),
            ),
          const NotificationBellAction(),
        ],
      ),
      floatingActionButton: createTypes.isEmpty
          ? null
          : FloatingActionButton(
              backgroundColor: FamaColors.secondaryContainer,
              foregroundColor: FamaColors.onSecondaryContainer,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => MarketListingFormScreen(
                    allowedTypes: createTypes,
                    titleKey: widget.titleKey == 'Find Market' ? 'Add Input Listing' : 'Add Listing',
                  ),
                ),
              ).then((_) => _reload()),
              child: const Icon(Icons.add),
            ),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: FutureBuilder<List<MarketListingItem>>(
          future: _future,
          builder: (context, snapshot) {
            final all = _visibleItems(
              snapshot.data ?? const <MarketListingItem>[],
              viewAllowed,
            );
            final counts = {
              for (final tab in tabs)
                tab.id: tab.types == null
                    ? all.length
                    : all.where((e) => tab.types!.contains(e.type)).length,
            };
            final visible = _filtered(
              snapshot.data ?? const <MarketListingItem>[],
              viewAllowed,
            );
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                _buildHeader(context, viewAllowed),
                const SizedBox(height: 12),
                _buildTrustBanner(),
                const SizedBox(height: 12),
                _buildSearch(viewAllowed),
                if (tabs.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 42,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: tabs.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final tab = tabs[i];
                        final selected = tab.id == _selectedTab;
                        return ChoiceChip(
                          label: Text('${tab.label} ${counts[tab.id] ?? 0}'),
                          selected: selected,
                          onSelected: (_) {
                            final nextTab = _allTabs.firstWhere(
                              (t) => t.id == tab.id,
                              orElse: () => _allTabs.first,
                            );
                            final showInputs = nextTab.types == null ||
                                nextTab.types!.contains('agricultural_input');
                            setState(() {
                              _selectedTab = tab.id;
                              if (!showInputs) _selectedInputCategory = 'all';
                            });
                            if (!showInputs) _reload();
                          },
                          selectedColor: FamaColors.primary,
                          backgroundColor: Colors.white,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : FamaColors.onBackground,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                          side: BorderSide(color: selected ? FamaColors.primary : FamaColors.outlineVariant),
                        );
                      },
                    ),
                  ),
                ],
                if (_showInputCategories(viewAllowed)) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: inputCategories.length + 1,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        if (i == 0) {
                          return ChoiceChip(
                            label: const Text('All Inputs'),
                            selected: _selectedInputCategory == 'all',
                            onSelected: (_) => _selectInputCategory('all'),
                            selectedColor: FamaColors.primary,
                            backgroundColor: Colors.white,
                            labelStyle: TextStyle(
                              color: _selectedInputCategory == 'all' ? Colors.white : FamaColors.onBackground,
                              fontWeight: FontWeight.w600,
                              fontSize: 11,
                            ),
                            side: BorderSide(
                              color: _selectedInputCategory == 'all' ? FamaColors.primary : FamaColors.outlineVariant,
                            ),
                          );
                        }
                        final category = inputCategories[i - 1];
                        final selected = _selectedInputCategory == category.value;
                        return ChoiceChip(
                          avatar: Icon(category.icon, size: 14),
                          label: Text(category.label),
                          selected: selected,
                          onSelected: (_) => _selectInputCategory(category.value),
                          selectedColor: FamaColors.primary,
                          backgroundColor: Colors.white,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : FamaColors.onBackground,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                          side: BorderSide(
                            color: selected ? FamaColors.primary : FamaColors.outlineVariant,
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                const FeaturedBanner(),
                const SizedBox(height: 8),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (snapshot.hasError)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('Could not load marketplace listings: ${snapshot.error}'),
                  )
                else if (visible.isEmpty)
                  _buildEmpty(viewAllowed)
                else
                  ..._buildSections(visible, tabs),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Set<String>? allowed) {
    final isInputOnly =
        allowed != null && allowed.length == 1 && allowed.contains('agricultural_input');
    final isServiceOnly =
        allowed != null && allowed.length == 1 && allowed.contains('service');

    final badge = isInputOnly ? 'INPUT DEALER NETWORK' : 'MAAIF Certified Network';
    final title = isInputOnly
        ? 'Agricultural Inputs Marketplace'
        : isServiceOnly
            ? 'Extension & Veterinary Services'
            : 'FAMA Marketplace';
    final subtitle = isInputOnly
        ? 'Browse certified seeds, fertilizers, and farm inputs from verified agro-dealers. List your own inputs through Find Market.'
        : isServiceOnly
            ? 'Browse extension and veterinary services from verified providers.'
            : 'Browse farm produce, certified inputs, and extension services from verified FAMA members.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: FamaColors.primary, borderRadius: BorderRadius.circular(10)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.verified, size: 14, color: Colors.white),
                  const SizedBox(width: 4),
                  Text(badge, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            Text('Verified marketplace', style: TextStyle(fontSize: 12, color: FamaColors.onBackground.withValues(alpha: 0.55))),
          ],
        ),
        const SizedBox(height: 10),
        Text(title, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(fontSize: 13, color: FamaColors.onBackground.withValues(alpha: 0.7), height: 1.4),
        ),
      ],
    );
  }

  Widget _buildTrustBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FamaColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FamaColors.primary.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.security_outlined, color: FamaColors.primary),
              SizedBox(width: 10),
              Expanded(
                child: Text('100% Protected by FAMA Mobile Money Escrow', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            "Pay only after you confirm delivery. Your money is safe until you're satisfied.",
            style: TextStyle(fontSize: 12, color: FamaColors.onBackground.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: 10),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _TrustPill(icon: Icons.storefront_outlined, label: 'Free Depot Pickup'),
              _TrustPill(icon: Icons.qr_code_scanner, label: 'SMS Scratch Verified'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearch(Set<String>? allowed) {
    final hint = (allowed != null && allowed.length == 1 && allowed.contains('agricultural_input'))
        ? 'Search seeds, fertilizer, sprays...'
        : (allowed != null && allowed.length == 1 && allowed.contains('service'))
            ? 'Search extension or vet services...'
            : 'Search produce, inputs, or services...';
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            onSubmitted: (_) => _reload(),
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: FamaColors.surfaceContainer,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: _reload,
          icon: const Icon(Icons.tune),
          style: IconButton.styleFrom(backgroundColor: FamaColors.surfaceContainer, foregroundColor: FamaColors.primary),
        ),
      ],
    );
  }

  Widget _buildEmpty(Set<String>? allowed) {
    final message = (allowed != null && allowed.length == 1 && allowed.contains('agricultural_input'))
        ? 'Verified agricultural input listings will appear here once they are published.'
        : (allowed != null && allowed.length == 1 && allowed.contains('service'))
            ? 'Verified extension and vet service listings will appear here once they are published.'
            : 'Verified listings will appear here once they are published.';
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.4))),
      child: Column(
        children: [
          const Icon(Icons.storefront_outlined, size: 40, color: FamaColors.primary),
          const SizedBox(height: 10),
          const Text('No listings yet', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: FamaColors.onBackground.withValues(alpha: 0.65)),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSections(
    List<MarketListingItem> items,
    List<_MarketTab> tabs,
  ) {
    Widget section(String title, IconData icon, Color color, List<MarketListingItem> sectionItems) {
      if (sectionItems.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 10),
            child: Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 8),
                Text(title.toUpperCase(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: FamaColors.onBackground.withValues(alpha: 0.65), letterSpacing: 0.4)),
              ],
            ),
          ),
          ...sectionItems.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _MarketListingCard(item: item),
              )),
        ],
      );
    }

    final showSections = _selectedTab == 'all' || tabs.isEmpty;
    if (!showSections) {
      final tab = _allTabs.firstWhere((t) => t.id == _selectedTab, orElse: () => _allTabs.first);
      return [section(tab.label, tab.icon, FamaColors.primary, items)];
    }

    final inputs = items.where((e) => e.type == 'agricultural_input').toList();
    final products = items.where((e) => e.type == 'product').toList();
    final services = items.where((e) => e.type == 'service' && !e.isVeterinary).toList();
    final vet = items.where((e) => e.isVeterinary).toList();
    return [
      section('Certified Farm Inputs', Icons.inventory_2_outlined, FamaColors.primary, inputs),
      section('Farm Produce', Icons.agriculture_outlined, FamaColors.secondary, products),
      section('Extension Worker Services', Icons.handshake_outlined, Colors.blue.shade700, services),
      section('Veterinary Services', Icons.pets_outlined, Colors.red.shade600, vet),
    ];
  }
}

class _TrustPill extends StatelessWidget {
  const _TrustPill({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: FamaColors.outlineVariant)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: FamaColors.primary),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class _MarketListingCard extends StatelessWidget {
  const _MarketListingCard({required this.item});
  final MarketListingItem item;

  @override
  Widget build(BuildContext context) {
    final imageUrl = storageUrl(item.firstImagePath);
    final location = [item.sellerDistrict, item.sellerSubcounty].whereType<String>().where((e) => e.isNotEmpty).join(', ');
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MarketListingDetailScreen(listingId: item.id, initial: item))),
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.5))),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            SizedBox(
              height: 170,
              width: double.infinity,
              child: imageUrl != null
                  ? CachedNetworkImage(imageUrl: imageUrl, fit: BoxFit.cover, errorWidget: (_, __, ___) => _imagePlaceholder())
                  : _imagePlaceholder(),
            ),
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(color: FamaColors.primary, borderRadius: BorderRadius.circular(8)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.verified, size: 12, color: Colors.white),
                  SizedBox(width: 4),
                  Text('MAAIF Certified', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
            Positioned(
              right: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(999)),
                child: const Text('In Stock', style: TextStyle(color: FamaColors.primary, fontSize: 10, fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.typeLabel.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: FamaColors.secondary, letterSpacing: 0.4)),
              if (inputCategoryLabel(item.category) != null) ...[
                const SizedBox(height: 4),
                Text(
                  inputCategoryLabel(item.category)!,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: FamaColors.primary),
                ),
              ],
              const SizedBox(height: 6),
              Text(item.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              if (item.description != null && item.description!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(item.description!, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: FamaColors.onBackground.withValues(alpha: 0.68), height: 1.35)),
              ],
              const SizedBox(height: 8),
              Row(children: [
                const Icon(Icons.storefront_outlined, size: 14, color: FamaColors.primary),
                const SizedBox(width: 4),
                Expanded(child: Text(item.sellerName ?? 'Verified Dealer', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: FamaColors.onBackground.withValues(alpha: 0.65)))),
              ]),
              if (location.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(location, style: TextStyle(fontSize: 11, color: FamaColors.onBackground.withValues(alpha: 0.55))),
                ),
              const SizedBox(height: 12),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(item.unit != null && item.unit!.isNotEmpty ? 'Price per ${item.unit}' : 'Price', style: TextStyle(fontSize: 10, color: FamaColors.onBackground.withValues(alpha: 0.5))),
                    Text(item.price != null ? 'UGX ${item.price!.toStringAsFixed(0)}' : 'Contact for price', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: FamaColors.primary)),
                  ]),
                ),
                const Row(children: [Icon(Icons.lock_outline, size: 12, color: FamaColors.primary), SizedBox(width: 4), Text('Escrow', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: FamaColors.primary))]),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MarketListingDetailScreen(listingId: item.id, initial: item))),
                    icon: const Icon(Icons.visibility_outlined, size: 16),
                    label: const Text('View Details'),
                    style: OutlinedButton.styleFrom(foregroundColor: FamaColors.onBackground, side: const BorderSide(color: FamaColors.outlineVariant)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MarketListingDetailScreen(listingId: item.id, initial: item))),
                    icon: const Icon(Icons.lock_outline, size: 16),
                    label: const Text('Escrow Order'),
                  ),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: FamaColors.primary.withValues(alpha: 0.06),
      child: const Center(child: Icon(Icons.agriculture_outlined, size: 48, color: FamaColors.primary)),
    );
  }
}

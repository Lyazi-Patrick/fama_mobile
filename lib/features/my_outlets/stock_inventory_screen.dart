import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/widgets/fama_toast.dart';
import '../../core/network/asset_url.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/marketplace.dart';
import '../../services/marketplace_service.dart';
import '../marketplace/product_detail_screen.dart';
import '../shared/section_page_header.dart';
import 'add_edit_outlet_screen.dart';
import 'add_edit_product_screen.dart';

/// Dealer "Inventory & Stock" page, mirroring dealer/products/index.blade.php.
///
/// The website uses outlet products (not Find Market listings) for stock, so
/// this screen flattens /api/my-outlets into one inventory list and offers the
/// same summary cards, status filters, search, outlet filter and card actions.
class StockInventoryScreen extends StatefulWidget {
  const StockInventoryScreen({
    super.key,
    this.titleKey = 'Inventory & Stock',
    this.initialOutletId,
  });

  final String titleKey;

  /// When opened from an outlet card, show only that branch's stock.
  final int? initialOutletId;

  @override
  State<StockInventoryScreen> createState() => _StockInventoryScreenState();
}

class _StockInventoryScreenState extends State<StockInventoryScreen> {
  final _service = MarketplaceService();
  final _searchController = TextEditingController();
  late Future<List<Outlet>> _future;
  String _statusFilter = 'all';
  int? _outletFilter;

  @override
  void initState() {
    super.initState();
    _outletFilter = widget.initialOutletId;
    _future = _service.fetchMyOutlets();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _reload() => setState(() => _future = _service.fetchMyOutlets());

  Future<void> _addProduct(List<Outlet> outlets) async {
    if (outlets.isEmpty) {
      final added = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const AddEditOutletScreen()),
      );
      if (added == true) _reload();
      return;
    }
    if (outlets.length == 1) {
      await _openProductForm(outlets.first.id);
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Select Branch Outlet',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const Text(
                'Choose where this product will be stocked',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              ...outlets.map(
                (outlet) => ListTile(
                  leading: const Icon(Icons.store_outlined, color: FamaColors.primary),
                  title: Text(outlet.name),
                  subtitle: Text(
                    outlet.textLocation ?? 'Location coordinates set',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                  onTap: () {
                    Navigator.of(context).pop();
                    _openProductForm(outlet.id);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openProductForm(int outletId, {Product? product}) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddEditProductScreen(outletId: outletId, product: product),
      ),
    );
    if (changed == true) _reload();
  }

  Future<void> _delete(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this product?'),
        content: Text(
          '"${product.name}" will be removed from your depot inventory and the FAMA marketplace.',
        ),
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
      await _service.deleteProduct(product.id);
      if (mounted) {
        showFamaToast(context, 'Product deleted and removed from the marketplace.');
      }
      _reload();
    } catch (_) {
      if (mounted) {
        showFamaToast(context, 'Could not delete this product. Please try again.', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.tr(context, widget.titleKey))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final outlets = await _service.fetchMyOutlets();
          if (mounted) await _addProduct(outlets);
        },
        icon: const Icon(Icons.add_circle_outline),
        label: const Text('Add New Product'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: FutureBuilder<List<Outlet>>(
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
                      'Could not load your stock: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              );
            }

            final outlets = snapshot.data ?? const <Outlet>[];
            final outletNames = {
              for (final outlet in outlets) outlet.id: outlet.name,
            };
            final allProducts = outlets.expand((o) => o.products).toList();
            final approved = allProducts.where((p) => p.status == 'approved').length;
            final pending = allProducts.where((p) => p.status == 'pending').length;
            final value = allProducts
                .where((p) => p.status == 'approved')
                .fold<double>(0, (sum, p) => sum + p.price);

            final filtered = allProducts.where((p) {
              final statusOk = _statusFilter == 'all' || p.status == _statusFilter;
              final outletOk = _outletFilter == null || p.outletId == _outletFilter;
              final query = _searchController.text.trim().toLowerCase();
              final searchOk = query.isEmpty || p.name.toLowerCase().contains(query);
              return statusOk && outletOk && searchOk;
            }).toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                _buildHeader(),
                const SizedBox(height: 14),
                _buildMetrics(allProducts.length, approved, pending, value, outlets.length),
                const SizedBox(height: 14),
                _buildFilters(outlets),
                if (_outletFilter != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ActionChip(
                      avatar: const Icon(Icons.store_outlined, size: 14),
                      label: Text(
                        'Branch: ${outletNames[_outletFilter] ?? 'Selected outlet'}',
                        style: const TextStyle(fontSize: 11),
                      ),
                      onPressed: () => setState(() => _outletFilter = null),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                if (filtered.isEmpty)
                  _EmptyStock(hasOutlets: outlets.isNotEmpty, onAdd: () => _addProduct(outlets))
                else
                  ...filtered.map(
                    (product) => _ProductCard(
                      product: product,
                      outletName: outletNames[product.outletId] ?? 'Main Hub',
                      onEdit: () => _openProductForm(product.outletId, product: product),
                      onView: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ProductDetailScreen(productId: product.id),
                        ),
                      ),
                      onDelete: () => _delete(product),
                    ),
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
      eyebrow: 'Dashboard • Depot Inventory',
      icon: Icons.inventory_2_outlined,
      title: 'Certified Inputs & Stock Inventory',
      subtitle:
          'Manage retail pricing, depot stock levels, and certification compliance across all registered outlets.',
    );
  }

  Widget _buildMetrics(int total, int approved, int pending, double value, int outlets) {
    final cards = [
      _Metric(label: 'LISTED INPUTS', value: '$total', unit: 'Products', caption: 'Across $outlets branches', icon: Icons.inventory_2_outlined, color: Colors.grey),
      _Metric(label: 'CERTIFIED & LIVE', value: '$approved', unit: 'Active', caption: 'Discoverable by farmers', icon: Icons.verified_outlined, color: FamaColors.primary),
      _Metric(label: 'PENDING REVIEW', value: '$pending', unit: 'Items', caption: 'Awaiting admin check', icon: Icons.pending_actions_outlined, color: Colors.amber),
      _Metric(label: 'ACTIVE VALUE', value: 'UGX ${value.toStringAsFixed(0)}', unit: '', caption: 'Total retail listing price', icon: Icons.payments_outlined, color: Colors.blue, compact: true),
    ];
    return SizedBox(
      height: 116,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cards.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) => SizedBox(width: 190, child: _MetricCard(metric: cards[i])),
      ),
    );
  }

  Widget _buildFilters(List<Outlet> outlets) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 3,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, i) {
                final values = ['all', 'approved', 'pending'];
                final labels = ['All', 'Certified', 'Pending'];
                final selected = _statusFilter == values[i];
                return ChoiceChip(
                  label: Text(labels[i], style: TextStyle(fontSize: 11, color: selected ? Colors.white : FamaColors.onBackground)),
                  selected: selected,
                  selectedColor: FamaColors.primary,
                  backgroundColor: const Color(0xFFF1F5F9),
                  side: BorderSide.none,
                  onSelected: (_) => setState(() => _statusFilter = values[i]),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search input name...',
              prefixIcon: const Icon(Icons.search, size: 18),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: FamaColors.outlineVariant.withValues(alpha: 0.5)),
              ),
            ),
          ),
          if (outlets.length > 1) ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<int?>(
              initialValue: _outletFilter,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Outlet',
                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              ),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('All Outlets')),
                ...outlets.map(
                  (o) => DropdownMenuItem<int?>(value: o.id, child: Text(o.name)),
                ),
              ],
              onChanged: (value) => setState(() => _outletFilter = value),
            ),
          ],
        ],
      ),
    );
  }
}

class _Metric {
  const _Metric({
    required this.label,
    required this.value,
    required this.unit,
    required this.caption,
    required this.icon,
    required this.color,
    this.compact = false,
  });

  final String label;
  final String value;
  final String unit;
  final String caption;
  final IconData icon;
  final Color color;
  final bool compact;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.metric});

  final _Metric metric;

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
                Text(metric.label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Colors.grey)),
                const SizedBox(height: 5),
                Text(
                  metric.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: metric.compact ? 13 : 21, fontWeight: FontWeight.w800),
                ),
                if (metric.unit.isNotEmpty)
                  Text(metric.unit, style: const TextStyle(fontSize: 10, color: Colors.grey)),
                const SizedBox(height: 2),
                Text(metric.caption, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: Colors.grey)),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: metric.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(metric.icon, color: metric.color, size: 18),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.outletName,
    required this.onEdit,
    required this.onView,
    required this.onDelete,
  });

  final Product product;
  final String outletName;
  final VoidCallback onEdit;
  final VoidCallback onView;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final imageUrl = storageUrl(product.imagePath);
    final badgeColor = product.status == 'approved'
        ? const Color(0xFF059669)
        : product.status == 'rejected'
            ? const Color(0xFFDC2626)
            : const Color(0xFFF59E0B);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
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
                height: 150,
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
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    product.statusLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.store_outlined, size: 13, color: Colors.grey),
                    const SizedBox(width: 5),
                    Text(
                      outletName,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  product.name,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                if (product.description != null && product.description!.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    product.description!,
                    style: const TextStyle(fontSize: 11, color: Colors.grey, height: 1.4),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (product.tags.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 5,
                    children: product.tags
                        .map(
                          (tag) => Chip(
                            label: Text('#$tag', style: const TextStyle(fontSize: 9)),
                            backgroundColor: const Color(0xFFF1F5F9),
                            side: BorderSide.none,
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  'UGX ${product.price.toStringAsFixed(0)} / unit',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: FamaColors.primary,
                  ),
                ),
                if (product.status == 'rejected' &&
                    product.adminComments != null &&
                    product.adminComments!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Rejection Reason:',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF991B1B),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          product.adminComments!,
                          style: const TextStyle(fontSize: 10, color: Color(0xFFB91C1C)),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 15),
                        label: const Text('Update Stock'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(38),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    if (product.status == 'approved') ...[
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'View in Marketplace',
                        onPressed: onView,
                        icon: const Icon(Icons.visibility_outlined, color: FamaColors.primary),
                        style: IconButton.styleFrom(
                          backgroundColor: FamaColors.primary.withValues(alpha: 0.1),
                        ),
                      ),
                    ],
                    IconButton(
                      tooltip: 'Delete',
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline, color: FamaColors.error, size: 19),
                    ),
                  ],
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
      color: const Color(0xFFF0FDF4),
      child: const Icon(Icons.eco_outlined, size: 44, color: FamaColors.primary),
    );
  }
}

class _EmptyStock extends StatelessWidget {
  const _EmptyStock({required this.hasOutlets, required this.onAdd});

  final bool hasOutlets;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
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
            child: const Icon(Icons.inventory_2_outlined, size: 32, color: FamaColors.primary),
          ),
          const SizedBox(height: 16),
          const Text(
            'No Inputs in Your Inventory Yet',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'List certified seeds, fertilizers, vet medicines or tools so '
            'farmers in your district can find them.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_circle_outlined),
            label: Text(hasOutlets ? 'Add First Product' : 'Register Outlet First'),
          ),
        ],
      ),
    );
  }
}

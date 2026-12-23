import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/marketplace.dart';
import '../../services/marketplace_service.dart';
import '../shared/section_page_header.dart';
import 'add_edit_outlet_screen.dart';
import 'add_edit_product_screen.dart';
import 'stock_inventory_screen.dart';

/// Dealer "My Outlets" page, mirroring dealer/outlets/index.blade.php.
///
/// Metrics, outlet cards (tags, location, contact) and the two card actions
/// all come from the website. Branch management opens the stock inventory
/// screen pre-filtered to that outlet, which is the mobile equivalent of the
/// website's outlet detail + branch stock grid.
class MyOutletsScreen extends StatefulWidget {
  const MyOutletsScreen({super.key, this.titleKey = 'My Outlets'});

  final String titleKey;

  @override
  State<MyOutletsScreen> createState() => _MyOutletsScreenState();
}

class _MyOutletsScreenState extends State<MyOutletsScreen> {
  final _service = MarketplaceService();
  late Future<List<Outlet>> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchMyOutlets();
  }

  void _reload() => setState(() => _future = _service.fetchMyOutlets());

  Future<void> _addOutlet() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddEditOutletScreen()),
    );
    if (created == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.tr(context, widget.titleKey))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addOutlet,
        icon: const Icon(Icons.add_business_outlined),
        label: const Text('Add New Outlet'),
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
                      'Could not load your outlets: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              );
            }

            final outlets = snapshot.data ?? const <Outlet>[];
            var productCount = 0;
            var approvedCount = 0;
            for (final outlet in outlets) {
              productCount += outlet.products.length;
              approvedCount += outlet.products
                  .where((p) => p.status == 'approved')
                  .length;
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                _buildHeader(),
                const SizedBox(height: 14),
                _buildMetrics(outlets.length, productCount, approvedCount),
                const SizedBox(height: 20),
                _buildSectionTitle(outlets.length),
                const SizedBox(height: 10),
                if (outlets.isEmpty)
                  _EmptyOutlets(onAdd: _addOutlet)
                else
                  ...outlets.map(
                    (outlet) => _OutletCard(
                      outlet: outlet,
                      onManage: () async {
                        final changed = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => StockInventoryScreen(
                              titleKey: outlet.name,
                              initialOutletId: outlet.id,
                            ),
                          ),
                        );
                        if (changed == true) _reload();
                      },
                      onAddItem: () async {
                        final added = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) =>
                                AddEditProductScreen(outletId: outlet.id),
                          ),
                        );
                        if (added == true) _reload();
                      },
                      onEdit: () async {
                        final updated = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) =>
                                AddEditOutletScreen(outlet: outlet),
                          ),
                        );
                        if (updated == true) _reload();
                      },
                    ),
                  ),
                const SizedBox(height: 18),
                _buildTip(),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return SectionPageHeader(
      eyebrow: 'Dashboard • Depot Hub Network',
      icon: Icons.store_outlined,
      title: 'My Depot Outlets & Branches',
      subtitle:
          'Manage your physical store locations, storekeeper contacts, and branch inventory distribution across Uganda.',
      actionLabel: 'Add New Outlet',
      actionIcon: Icons.add_business_outlined,
      onAction: _addOutlet,
    );
  }

  Widget _buildMetrics(int outlets, int products, int approved) {
    final cards = [
      _MetricCard(
        label: 'REGISTERED DEPOTS',
        value: '$outlets',
        unit: outlets == 1 ? 'Branch' : 'Branches',
        caption: 'Physical collection hubs',
        icon: Icons.store_outlined,
        iconColor: FamaColors.primary,
      ),
      _MetricCard(
        label: 'STOCKED INPUTS',
        value: '$products',
        unit: 'Items',
        caption: '$approved live and certified',
        icon: Icons.inventory_2_outlined,
        iconColor: Colors.amber,
      ),
      const _MetricCard(
        label: 'DEPOT NETWORK STATUS',
        value: 'Open for Pickups',
        unit: '',
        caption: 'OTP verification ready',
        icon: Icons.verified_outlined,
        iconColor: Colors.blue,
        compactValue: true,
      ),
    ];
    return SizedBox(
      height: 116,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cards.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) => SizedBox(width: 190, child: cards[i]),
      ),
    );
  }

  Widget _buildSectionTitle(int count) {
    return Row(
      children: [
        const Text(
          'All Registered Locations',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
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

  Widget _buildTip() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFFE082)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline, color: Color(0xFFB45309), size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Agro-Dealer Hub Recommendation:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF78350F),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Keep your storekeeper contact numbers updated during the '
                  'planting window. Farmers often call ahead to confirm hybrid '
                  'seeds and top-dressing fertilizer are in stock.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF92400E),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.caption,
    required this.icon,
    required this.iconColor,
    this.compactValue = false,
  });

  final String label;
  final String value;
  final String unit;
  final String caption;
  final IconData icon;
  final Color iconColor;
  final bool compactValue;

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
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compactValue ? 13 : 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (unit.isNotEmpty)
                  Text(unit, style: const TextStyle(fontSize: 10, color: Colors.grey)),
                const SizedBox(height: 2),
                Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 9, color: Colors.grey),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
        ],
      ),
    );
  }
}

class _OutletCard extends StatelessWidget {
  const _OutletCard({
    required this.outlet,
    required this.onManage,
    required this.onAddItem,
    required this.onEdit,
  });

  final Outlet outlet;
  final VoidCallback onManage;
  final VoidCallback onAddItem;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final products = outlet.products.length;
    final location = outlet.textLocation ?? 'Location coordinates set';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: FamaColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.storefront_outlined, color: FamaColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      outlet.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: FamaColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        '$products ${products == 1 ? 'Product' : 'Products'}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: FamaColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 6, color: Color(0xFF059669)),
                    SizedBox(width: 4),
                    Text(
                      'Active Hub',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF065F46),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (outlet.description != null && outlet.description!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              outlet.description!,
              style: const TextStyle(fontSize: 11, color: Colors.grey, height: 1.4),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (outlet.tags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              children: outlet.tags
                  .map(
                    (tag) => Chip(
                      label: Text(
                        '#$tag',
                        style: const TextStyle(fontSize: 10),
                      ),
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
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9F9FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.location_on_outlined, size: 15, color: FamaColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        location,
                        style: const TextStyle(fontSize: 11, color: Color(0xFF334155)),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (outlet.contact != null && outlet.contact!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.call_outlined, size: 15, color: Colors.grey),
                      const SizedBox(width: 8),
                      Text(
                        outlet.contact!,
                        style: const TextStyle(fontSize: 11, color: Color(0xFF334155)),
                      ),
                    ],
                  ),
                ],
                if (outlet.email != null && outlet.email!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.mail_outline, size: 15, color: Colors.grey),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          outlet.email!,
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: onManage,
                  style: FilledButton.styleFrom(
                    backgroundColor: FamaColors.primary,
                    minimumSize: const Size.fromHeight(40),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Manage Branch'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: onAddItem,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add Item'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(40),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 15),
              label: const Text('Edit Outlet'),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyOutlets extends StatelessWidget {
  const _EmptyOutlets({required this.onAdd});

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
            child: const Icon(Icons.storefront_outlined, size: 32, color: FamaColors.primary),
          ),
          const SizedBox(height: 16),
          const Text(
            'No Depot Outlets Registered Yet',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Register your physical store locations so farmers can choose a '
            'convenient pickup hub near them.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_business_outlined),
            label: const Text('Register Your First Depot'),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/chat_message.dart';

/// Real FAMA depot/outlet listing returned by `search_products`.
class RecommendedProductCard extends StatelessWidget {
  const RecommendedProductCard({
    super.key,
    required this.product,
    required this.onOrder,
    this.busy = false,
  });

  final RecommendedProduct product;
  final VoidCallback onOrder;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final p = product;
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
          Text(p.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text(
            [
              if (p.outletName != null && p.outletName!.isNotEmpty) 'Listed by ${p.outletName}',
              if (p.price != null) 'UGX ${p.price!.toStringAsFixed(0)}${p.unit != null ? ' / ${p.unit}' : ''}',
              if (p.district != null && p.district!.isNotEmpty) p.district,
            ].join(' · '),
            style: TextStyle(fontSize: 12, color: FamaColors.onBackground.withValues(alpha: 0.65)),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: busy ? null : onOrder,
              icon: const Icon(Icons.shopping_bag_outlined, size: 16),
              label: Text(busy ? 'Preparing...' : 'Order from ${p.outletName ?? 'FAMA Depot'}'),
            ),
          ),
        ],
      ),
    );
  }
}

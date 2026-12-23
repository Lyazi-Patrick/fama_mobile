import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/fama_theme.dart';
import '../auth/auth_provider.dart';
import '../ads/ad_management_screen.dart';
import '../marketplace/my_market_listings_screen.dart';
import '../my_outlets/my_outlets_screen.dart';
import '../my_outlets/stock_inventory_screen.dart';
import '../my_services/my_services_screen.dart';
import '../role_upgrade/role_upgrade_screen.dart';
import '../settings/settings_screen.dart';
import '../subscriptions/subscriptions_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.titleKey = 'Profile'});

  final String titleKey;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.tr(context, titleKey)),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: FamaColors.primaryContainer.withValues(alpha: 0.2),
                child: Text(
                  (user?.name.isNotEmpty ?? false) ? user!.name[0].toUpperCase() : '?',
                  style: textTheme.headlineMedium?.copyWith(color: FamaColors.primary),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user?.name ?? '', style: textTheme.headlineMedium),
                    Text(user?.email ?? '', style: textTheme.bodyMedium),
                    if (user?.roles.isNotEmpty ?? false)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Wrap(
                          spacing: 6,
                          children: user!.roles
                              .map((r) => Chip(
                                    label: Text(r, style: const TextStyle(fontSize: 12)),
                                    backgroundColor: FamaColors.primaryContainer.withValues(alpha: 0.15),
                                    side: BorderSide.none,
                                    padding: EdgeInsets.zero,
                                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ))
                              .toList(),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Text('Account', style: textTheme.headlineMedium),
          const SizedBox(height: 8),
          if (!(user?.isDealer ?? false) || !(user?.isExtensionWorker ?? false))
            _ProfileTile(
              icon: Icons.trending_up,
              title: 'Upgrade your role',
              subtitle: (user?.isDealer ?? false)
                  ? 'Become an extension worker'
                  : (user?.isExtensionWorker ?? false)
                      ? 'Become a dealer'
                      : 'Become a dealer or extension worker',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const RoleUpgradeScreen()),
              ),
            ),
          // Dealers/workers only: subscriptions and ads are monetization
          // surfaces for people selling something on FAMA, not for a plain
          // farmer account.
          if ((user?.isDealer ?? false) || (user?.isExtensionWorker ?? false))
            _ProfileTile(
              icon: Icons.workspace_premium_outlined,
              title: 'Subscription plans',
              subtitle: 'Manage your FAMA subscription',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SubscriptionsScreen()),
              ),
            ),
          // Dealer-only: farmers who haven't upgraded have nothing to
          // manage here, so this tile simply doesn't appear for them.
          if (user?.isDealer ?? false) ...[
            _ProfileTile(
              icon: Icons.storefront_outlined,
              title: 'My outlets & products',
              subtitle: 'Manage what you sell',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MyOutletsScreen()),
              ),
            ),
            _ProfileTile(
              icon: Icons.inventory_2_outlined,
              title: 'Inventory & Stock',
              subtitle: 'Manage certified inputs and pricing',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const StockInventoryScreen()),
              ),
            ),
          ],
          // Extension-worker-only: matches WorkerServiceForm.php / the
          // "My Worker Profile" edit endpoint, neither useful to a farmer.
          if (user?.isExtensionWorker ?? false)
            _ProfileTile(
              icon: Icons.agriculture_outlined,
              title: 'My services & profile',
              subtitle: 'Manage the services you offer',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MyServicesScreen()),
              ),
            ),
          if ((user?.isFarmer ?? false) ||
              (user?.isExtensionWorker ?? false) ||
              (user?.isDealer ?? false))
            _ProfileTile(
              icon: Icons.list_alt_outlined,
              title: 'My Market Listings',
              subtitle: 'Track your listings and review status',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => const MyMarketListingsScreen()),
              ),
            ),
          if ((user?.isDealer ?? false) || (user?.isExtensionWorker ?? false))
            _ProfileTile(
              icon: Icons.campaign_outlined,
              title: 'Ad Management',
              subtitle: 'Track requests and advertise on FAMA',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AdManagementScreen()),
              ),
            ),
          const SizedBox(height: 24),
          const Divider(color: FamaColors.outlineVariant),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => auth.logout(),
            style: OutlinedButton.styleFrom(
              foregroundColor: FamaColors.error,
              side: const BorderSide(color: FamaColors.error),
            ),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: FamaColors.surfaceContainerLow,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: FamaColors.primaryContainer.withValues(alpha: 0.15),
          child: Icon(icon, color: FamaColors.primary),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

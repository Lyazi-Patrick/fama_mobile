import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/service_request.dart';
import '../../services/service_request_api_service.dart';
import '../ads/ad_management_screen.dart';
import '../assistant/assistant_chat_screen.dart';
import '../auth/auth_provider.dart';
import '../marketplace/featured_banner.dart';
import '../marketplace/my_market_listings_screen.dart';
import '../my_outlets/my_outlets_screen.dart';
import '../my_outlets/stock_inventory_screen.dart';
import '../profile/profile_screen.dart';
import '../service_requests/service_request_detail_screen.dart';
import '../service_requests/service_request_form_screen.dart';
import '../shared/language_switcher_button.dart';
import '../shared/notification_bell.dart';
import '../subscriptions/subscriptions_screen.dart';

/// Role-tailored Home Dashboard mirroring the website's
/// Farmer / Input Dealer / Extension Worker dashboards.
class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({
    super.key,
    required this.onSwitchTab,
    this.titleKey = 'Home',
  });

  /// Switches the parent shell to a destination by its stable key, so the
  /// dashboard cards still work when each role's tabs are in a different order.
  final void Function(String destinationKey) onSwitchTab;
  final String titleKey;

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  final _requestService = ServiceRequestApiService();
  late Future<List<ServiceRequestItem>> _requestsFuture;

  @override
  void initState() {
    super.initState();
    _requestsFuture = _loadRequests();
  }

  Future<List<ServiceRequestItem>> _loadRequests() async {
    try {
      return await _requestService.fetchMine();
    } catch (_) {
      return [];
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return 'Good morning';
    if (hour >= 12 && hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _greetingMessage({required bool isDealer, required bool isWorker}) {
    final hour = DateTime.now().hour;
    final period = (hour >= 5 && hour < 12)
        ? 'morning'
        : (hour >= 12 && hour < 17 ? 'afternoon' : 'evening');
    if (isDealer) {
      return switch (period) {
        'morning' => 'Stock your depot and reach farmers starting their day.',
        'afternoon' => 'Manage your products, depot stock and promoted campaigns.',
        _ => "Review today's depot activity and prepare tomorrow's offers.",
      };
    }
    if (isWorker) {
      return switch (period) {
        'morning' => "Check your assigned farm visits and plan today's routes.",
        'afternoon' => 'Stay on top of farmer requests and your service profile.',
        _ => "Wrap up today's visits and review upcoming assignments.",
      };
    }
    return switch (period) {
      'morning' => 'Start your day with fresh market prices and nearby specialists.',
      'afternoon' => 'Find farm inputs, compare offers and request expert help.',
      _ => 'Review your service requests and plan tomorrow on the farm.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final isDealer = user?.isDealer ?? false;
    final isWorker = user?.isExtensionWorker ?? false;

    final roleBadge = isDealer
        ? AppStrings.tr(context, 'Agro-Dealers')
        : isWorker
            ? AppStrings.tr(context, 'Extension Workers')
            : AppStrings.tr(context, 'Farmers');

    return Scaffold(
      backgroundColor: FamaColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        titleSpacing: 16,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/icon/icon.png',
                width: 30,
                height: 30,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.eco, color: FamaColors.primary),
              ),
            ),
            const SizedBox(width: 8),
            const Text('FAMA',
                style: TextStyle(
                    fontWeight: FontWeight.w800, color: FamaColors.primary)),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: FamaColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'Uganda',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: FamaColors.primary),
              ),
            ),
          ],
        ),
        actions: [
          const LanguageSwitcherButton(),
          const SizedBox(width: 4),
          const NotificationBellAction(),
          IconButton(
            tooltip: AppStrings.tr(context, 'Profile'),
            icon: const Icon(Icons.person_outline),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() => _requestsFuture = _loadRequests());
          await _requestsFuture;
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            // Welcome identity banner
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [FamaColors.primaryContainer, FamaColors.primary],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_greeting()}, ${user?.name ?? ''}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          roleBadge,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _greetingMessage(isDealer: isDealer, isWorker: isWorker),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      height: 1.35,
                    ),
                  ),
                  if (user?.district != null && user!.district!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.location_on,
                            size: 14, color: FamaColors.secondary),
                        const SizedBox(width: 4),
                        Text(
                          [user.subcounty, user.district]
                              .where((e) => e != null && e.isNotEmpty)
                              .join(', '),
                          style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 6),
            const FeaturedBanner(compact: true),
            const SizedBox(height: 12),

            if (isDealer) ...[
              Text(AppStrings.tr(context, 'Quick Actions'),
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(fontSize: 17)),
              const SizedBox(height: 10),
              _DashboardCard(
                icon: Icons.storefront,
                iconBg: const Color(0xFFE6F4F1),
                iconColor: FamaColors.primary,
                title: AppStrings.tr(context, 'My Outlets & Products'),
                description:
                    'Manage your outlets, stock items, and agro-input listings.',
                actionLabel: AppStrings.tr(context, 'My Outlets & Products'),
                onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MyOutletsScreen())),
              ),
              const SizedBox(height: 12),
              _DashboardCard(
                icon: Icons.inventory_2_outlined,
                iconBg: FamaColors.secondaryContainer,
                iconColor: FamaColors.onSecondaryContainer,
                title: AppStrings.tr(context, 'Inventory & Stock'),
                description:
                    'Manage certified input pricing and stock across your depots.',
                actionLabel: AppStrings.tr(context, 'Inventory & Stock'),
                isAmber: true,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const StockInventoryScreen())),
              ),
              const SizedBox(height: 12),
              _DashboardCard(
                icon: Icons.list_alt_outlined,
                iconBg: const Color(0xFFE8EAF3),
                iconColor: FamaColors.primary,
                title: AppStrings.tr(context, 'My Market Listings'),
                description:
                    'Track your agricultural input listings and review outcomes.',
                actionLabel: AppStrings.tr(context, 'My Market Listings'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => const MyMarketListingsScreen()),
                ),
              ),
              const SizedBox(height: 12),
              _DashboardCard(
                icon: Icons.campaign_outlined,
                iconBg: FamaColors.secondaryContainer,
                iconColor: FamaColors.onSecondaryContainer,
                title: AppStrings.tr(context, 'Ad Management'),
                description:
                    'Track ad requests and create promotional banners for farmers.',
                actionLabel: AppStrings.tr(context, 'Ad Management'),
                isAmber: true,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const AdManagementScreen())),
              ),
              const SizedBox(height: 12),
              _DashboardCard(
                icon: Icons.workspace_premium_outlined,
                iconBg: const Color(0xFFE8EAF3),
                iconColor: FamaColors.primary,
                title: AppStrings.tr(context, 'Subscription Plans'),
                description:
                    'Upgrade visibility and unlock priority marketplace placement.',
                actionLabel: AppStrings.tr(context, 'Subscription Plans'),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const SubscriptionsScreen())),
              ),
            ] else if (isWorker) ...[
              Text(AppStrings.tr(context, 'Quick Actions'),
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(fontSize: 17)),
              const SizedBox(height: 10),
              _DashboardCard(
                icon: Icons.assignment_outlined,
                iconBg: const Color(0xFFE6F4F1),
                iconColor: FamaColors.primary,
                title: AppStrings.tr(context, 'Assigned Requests'),
                description:
                    'View farmer requests assigned to you, accept visits, and coordinate via FAMA.',
                actionLabel: AppStrings.tr(context, 'Assigned Requests'),
                onTap: () => widget.onSwitchTab('assigned_requests'),
              ),
              const SizedBox(height: 12),
              _DashboardCard(
                icon: Icons.agriculture_outlined,
                iconBg: FamaColors.secondaryContainer,
                iconColor: FamaColors.onSecondaryContainer,
                title: AppStrings.tr(context, 'My Services'),
                description:
                    'Manage your official FAMA catalog services, specializations and coverage.',
                actionLabel: AppStrings.tr(context, 'My Services'),
                isAmber: true,
                onTap: () => widget.onSwitchTab('services'),
              ),
              const SizedBox(height: 12),
              _DashboardCard(
                icon: Icons.campaign_outlined,
                iconBg: const Color(0xFFE8EAF3),
                iconColor: FamaColors.primary,
                title: AppStrings.tr(context, 'Ad Management'),
                description:
                    'Promote your field advisory services to farmers in your district.',
                actionLabel: AppStrings.tr(context, 'Ad Management'),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const AdManagementScreen())),
              ),
            ] else ...[
              // Farmer Primary Triage Cards (mirrors farmer/dashboard.blade.php)
              _DashboardCard(
                icon: Icons.psychology_alt,
                iconBg: const Color(0xFFA4F2DB),
                iconColor: FamaColors.primaryContainer,
                badge: '24/7 AI',
                title: AppStrings.tr(context, 'Ask FAMA AI'),
                description: AppStrings.tr(
                  context,
                  'Describe a crop disease, yellowing leaves, or sick livestock for instant agricultural diagnostic advice.',
                ),
                actionLabel: AppStrings.tr(context, 'Start AI Consultation'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => const AssistantChatScreen()),
                ),
              ),
              const SizedBox(height: 12),
              _DashboardCard(
                icon: Icons.medical_services_outlined,
                iconBg: FamaColors.secondaryContainer,
                iconColor: FamaColors.onSecondaryContainer,
                title: AppStrings.tr(context, 'Find Specialists'),
                description: AppStrings.tr(
                  context,
                  'Book a verified agronomist or veterinary specialist near your district.',
                ),
                actionLabel: AppStrings.tr(context, 'Submit Service Request'),
                isAmber: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => const ServiceRequestFormScreen()),
                ),
              ),
              const SizedBox(height: 12),
              _DashboardCard(
                icon: Icons.storefront_outlined,
                iconBg: const Color(0xFFE6F4F1),
                iconColor: FamaColors.primary,
                title: AppStrings.tr(context, 'Browse Marketplace'),
                description: AppStrings.tr(
                  context,
                  'Buy certified seeds, fertilizers, and farm inputs or explore services.',
                ),
                actionLabel: AppStrings.tr(context, 'Browse Marketplace'),
                onTap: () => widget.onSwitchTab('marketplace'),
              ),

              const SizedBox(height: 22),

              // Active Requests preview
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.tr(context, 'Recent Requests'),
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium
                        ?.copyWith(fontSize: 17),
                  ),
                  TextButton(
                    onPressed: () => widget.onSwitchTab('requests'),
                    child: Text(AppStrings.tr(context, 'View All')),
                  ),
                ],
              ),
              FutureBuilder<List<ServiceRequestItem>>(
                future: _requestsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final items = (snapshot.data ?? []).take(3).toList();
                  if (items.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: FamaColors.outlineVariant
                                .withValues(alpha: 0.6)),
                      ),
                      child: Center(
                        child: Text(
                          AppStrings.tr(context, 'No active requests yet'),
                          style: const TextStyle(
                              color: FamaColors.outline, fontSize: 13),
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: items.map((req) {
                      final isDispatched =
                          req.status == 'pending' && req.extensionWorkerId > 0;
                      final statusText = isDispatched
                          ? AppStrings.tr(context, 'Dispatched')
                          : req.status == 'interested'
                              ? AppStrings.tr(context, 'Assigned')
                              : req.status == 'completed'
                                  ? AppStrings.tr(context, 'Done')
                                  : AppStrings.tr(context, 'Waiting');
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        elevation: 0,
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                              color: FamaColors.outlineVariant
                                  .withValues(alpha: 0.5)),
                        ),
                        child: ListTile(
                          title: Text(
                            req.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          subtitle: req.extensionWorkerName != null
                              ? Text(req.extensionWorkerName!,
                                  style: const TextStyle(
                                      fontSize: 12, color: FamaColors.primary))
                              : null,
                          trailing: Chip(
                            label: Text(statusText,
                                style: const TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w700)),
                            backgroundColor: isDispatched
                                ? FamaColors.primary.withValues(alpha: 0.12)
                                : FamaColors.surfaceContainerLow,
                            side: BorderSide.none,
                          ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  ServiceRequestDetailScreen(request: req),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onTap,
    this.badge,
    this.isAmber = false,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String? badge;
  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback onTap;
  final bool isAmber;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: FamaColors.outlineVariant.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                    color: iconBg, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: FamaColors.onBackground),
                ),
              ),
              if (badge != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F4F1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge!,
                    style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: FamaColors.primaryContainer),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            description,
            style: TextStyle(
                fontSize: 13,
                color: FamaColors.onBackground.withValues(alpha: 0.72),
                height: 1.4),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: isAmber
                    ? FamaColors.secondary
                    : FamaColors.primaryContainer,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              icon: const Icon(Icons.arrow_forward, size: 17),
              label: Text(actionLabel,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

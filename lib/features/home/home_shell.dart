import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/network/fama_web.dart';
import '../../models/user.dart';
import '../admin/admin_web_links.dart';
import '../admin/admin_web_screen.dart';
import '../ads/ad_management_screen.dart';
import '../assistant/assistant_bubble.dart';
import '../auth/auth_provider.dart';
import '../marketplace/product_list_screen.dart';
import '../my_outlets/my_outlets_screen.dart';
import '../my_outlets/stock_inventory_screen.dart';
import '../my_services/my_services_screen.dart';
import '../profile/profile_screen.dart';
import '../providers/providers_screen.dart';
import '../service_requests/service_requests_screen.dart';
import '../shared/more_nav_sheet.dart';
import 'home_dashboard_screen.dart';

/// Bottom-nav shell shown once the user is logged in. Its destinations mirror
/// the role-specific links in the website's `livewire/layout/sidebar.blade.php`:
/// farmer, extension worker, input dealer and admin each keep the website's
/// labels, icons and order. "Ask FAMA AI" stays as the floating bubble, and
/// admin links open the desktop website because admin work is deliberately
/// not recreated in Flutter.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  String _selectedKey = 'home';

  void _switchTo(String key) {
    if (_selectedKey == key) return;
    setState(() => _selectedKey = key);
  }

  List<_Destination> _farmerDestinations() {
    return [
      _Destination(
        key: 'home',
        labelKey: 'Home',
        tabLabelKey: 'Home',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home,
        screen: HomeDashboardScreen(
          onSwitchTab: _switchTo,
          titleKey: 'Home',
        ),
      ),
      const _Destination(
        key: 'requests',
        labelKey: 'My Requests',
        tabLabelKey: 'Requests',
        icon: Icons.assignment_outlined,
        selectedIcon: Icons.assignment,
        screen: ServiceRequestsScreen(titleKey: 'My Requests'),
      ),
      const _Destination(
        key: 'specialists',
        labelKey: 'Find Specialists',
        tabLabelKey: 'Specialists',
        icon: Icons.medical_services_outlined,
        selectedIcon: Icons.medical_services,
        screen: ProvidersScreen(titleKey: 'Find Specialists'),
      ),
      const _Destination(
        key: 'marketplace',
        labelKey: 'Marketplace',
        tabLabelKey: 'Market',
        icon: Icons.storefront_outlined,
        selectedIcon: Icons.storefront,
        screen: ProductListScreen(titleKey: 'Marketplace'),
      ),
      const _Destination(
        key: 'profile',
        labelKey: 'My Farm Profile',
        tabLabelKey: 'Farm',
        icon: Icons.agriculture_outlined,
        selectedIcon: Icons.agriculture,
        screen: ProfileScreen(titleKey: 'My Farm Profile'),
      ),
    ];
  }

  List<_Destination> _workerDestinations() {
    return [
      _Destination(
        key: 'home',
        labelKey: 'Dashboard',
        tabLabelKey: 'Dashboard',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home,
        screen: HomeDashboardScreen(
          onSwitchTab: _switchTo,
          titleKey: 'Dashboard',
        ),
      ),
      const _Destination(
        key: 'services',
        labelKey: 'My Services',
        tabLabelKey: 'Services',
        icon: Icons.handshake_outlined,
        selectedIcon: Icons.handshake,
        screen: MyServicesScreen(titleKey: 'My Services'),
      ),
      const _Destination(
        key: 'marketplace',
        labelKey: 'Marketplace',
        tabLabelKey: 'Market',
        icon: Icons.storefront_outlined,
        selectedIcon: Icons.storefront,
        screen: ProductListScreen(
          titleKey: 'Marketplace',
          allowedTypes: {'service'},
        ),
      ),
      const _Destination(
        key: 'ads',
        labelKey: 'Ad Management',
        tabLabelKey: 'Ads',
        icon: Icons.campaign_outlined,
        selectedIcon: Icons.campaign,
        screen: AdManagementScreen(titleKey: 'Ad Management'),
      ),
    ];
  }

  List<_Destination> _dealerDestinations() {
    return [
      _Destination(
        key: 'home',
        labelKey: 'Dashboard',
        tabLabelKey: 'Dashboard',
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard,
        screen: HomeDashboardScreen(
          onSwitchTab: _switchTo,
          titleKey: 'Dashboard',
        ),
      ),
      const _Destination(
        key: 'outlets',
        labelKey: 'My Outlets',
        tabLabelKey: 'Outlets',
        icon: Icons.store_outlined,
        selectedIcon: Icons.store,
        screen: MyOutletsScreen(titleKey: 'My Outlets'),
      ),
      const _Destination(
        key: 'inventory',
        labelKey: 'Inventory & Stock',
        tabLabelKey: 'Stock',
        icon: Icons.inventory_2_outlined,
        selectedIcon: Icons.inventory_2,
        screen: StockInventoryScreen(titleKey: 'Inventory & Stock'),
      ),
      const _Destination(
        key: 'marketplace',
        labelKey: 'Find Market',
        tabLabelKey: 'Market',
        icon: Icons.add_business_outlined,
        selectedIcon: Icons.add_business,
        screen: ProductListScreen(
          titleKey: 'Find Market',
          allowedTypes: {'agricultural_input'},
        ),
      ),
      const _Destination(
        key: 'ads',
        labelKey: 'Ad Management',
        tabLabelKey: 'Ads',
        icon: Icons.campaign_outlined,
        selectedIcon: Icons.campaign,
        screen: AdManagementScreen(titleKey: 'Ad Management'),
      ),
    ];
  }

  List<_Destination> _adminDestinations() {
    return [
      for (final link in adminWebLinks)
        _Destination(
          key: 'admin:${link.path}',
          labelKey: link.labelKey,
          tabLabelKey: _adminTabLabelKey(link.labelKey),
          icon: link.icon,
          selectedIcon: link.selectedIcon,
          screen: AdminWebScreen(titleKey: link.labelKey),
          webPath: link.path,
        ),
    ];
  }

  String _adminTabLabelKey(String labelKey) {
    return switch (labelKey) {
      'Admin Dashboard' => 'Dashboard',
      'Service Requests' => 'Requests',
      'Upgrade Requests' => 'Upgrades',
      'Market Listings' => 'Market',
      _ => labelKey,
    };
  }

  /// The website renders independent role blocks, so a multi-role user sees
  /// each block in farmer -> extension worker -> dealer -> admin order.
  List<_Destination> _destinationsFor(AppUser? user) {
    final destinations = <_Destination>[];
    if (user?.isFarmer ?? false) destinations.addAll(_farmerDestinations());
    if (user?.isExtensionWorker ?? false) destinations.addAll(_workerDestinations());
    if (user?.isDealer ?? false) destinations.addAll(_dealerDestinations());
    if (user?.isAdmin ?? false) destinations.addAll(_adminDestinations());
    if (destinations.isEmpty) destinations.addAll(_farmerDestinations());
    return destinations;
  }

  _Destination _moreDestination(List<_Destination> destinations) {
    return _Destination(
      key: 'more',
      labelKey: 'More',
      tabLabelKey: 'More',
      icon: Icons.more_horiz,
      selectedIcon: Icons.more_horiz,
      screen: const SizedBox.shrink(),
      opensMore: true,
      moreDestinations: destinations,
    );
  }

  Future<void> _showMoreSheet(List<_Destination> destinations) async {
    final links = <MoreNavLink>[];
    for (final destination in destinations) {
      final webPath = destination.webPath;
      if (webPath != null) {
        links.add(MoreNavLink.web(
          labelKey: destination.labelKey,
          icon: destination.icon,
          selectedIcon: destination.selectedIcon,
          onTap: () => FamaWeb.open(webPath),
        ));
      } else {
        links.add(MoreNavLink(
          labelKey: destination.labelKey,
          icon: destination.icon,
          selectedIcon: destination.selectedIcon,
          onTap: () => _switchTo(destination.key),
        ));
      }
    }
    await MoreNavSheet.show(context, titleKey: 'More', links: links);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final destinations = _destinationsFor(user);

    // Material bottom bars are limited to a small number of comfortable taps.
    // Overflow links stay available in a sheet with their original labels/order.
    final navDestinations = destinations.length <= 5
        ? destinations
        : [...destinations.take(4), _moreDestination(destinations)];

    var selectedIndex = destinations.indexWhere((d) => d.key == _selectedKey);
    if (selectedIndex == -1) selectedIndex = 0;

    // The body and bottom bar use different lists when links overflow, so each
    // needs its own index. Hidden items opened from More keep the body index.
    var navSelectedIndex =
        navDestinations.indexWhere((d) => d.key == _selectedKey);
    if (navSelectedIndex == -1) navSelectedIndex = 0;

    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: selectedIndex,
            children: [
              for (final destination in destinations)
                KeyedSubtree(
                  key: ValueKey(destination.key),
                  child: destination.screen,
                ),
            ],
          ),
          // The AI assistant is currently trained for farmer workflows only.
          // Keep the floating bubble for farmer accounts until role-specific
          // assistant datasets are available.
          if (user?.isFarmer ?? false) const AssistantBubble(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: navSelectedIndex,
        onDestinationSelected: (index) {
          final destination = navDestinations[index];
          if (destination.webPath != null) {
            unawaited(FamaWeb.open(destination.webPath!));
            return;
          }
          if (destination.opensMore) {
            unawaited(_showMoreSheet(destination.moreDestinations ?? const []));
            return;
          }
          _switchTo(destination.key);
        },
        destinations: [
          for (final destination in navDestinations)
            NavigationDestination(
              icon: Icon(destination.icon),
              selectedIcon: Icon(destination.selectedIcon),
              label: AppStrings.tr(context, destination.tabLabelKey),
              tooltip: AppStrings.tr(context, destination.labelKey),
            ),
        ],
      ),
    );
  }
}

class _Destination {
  const _Destination({
    required this.key,
    required this.labelKey,
    required this.icon,
    required this.selectedIcon,
    required this.screen,
    String? tabLabelKey,
    this.webPath,
    this.opensMore = false,
    this.moreDestinations,
  }) : tabLabelKey = tabLabelKey ?? labelKey;

  final String key;
  final String labelKey;
  final String tabLabelKey;
  final IconData icon;
  final IconData selectedIcon;
  final Widget screen;
  final String? webPath;
  final bool opensMore;
  final List<_Destination>? moreDestinations;
}

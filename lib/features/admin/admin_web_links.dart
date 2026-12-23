import 'package:flutter/material.dart';
import '../../core/network/fama_web.dart';
import '../shared/more_nav_sheet.dart';

/// Mirrors the admin block of `resources/views/livewire/layout/sidebar.blade.php`.
/// Admin work stays on the website; these entries preserve the sidebar's
/// label, icon and order while opening the real Laravel pages.
class AdminWebLink {
  const AdminWebLink({
    required this.labelKey,
    required this.path,
    required this.icon,
    required this.selectedIcon,
  });

  final String labelKey;
  final String path;
  final IconData icon;
  final IconData selectedIcon;

  Future<bool> open() => FamaWeb.open(path);
}

const List<AdminWebLink> adminWebLinks = [
  AdminWebLink(
    labelKey: 'Admin Dashboard',
    path: 'admin/dashboard',
    icon: Icons.admin_panel_settings_outlined,
    selectedIcon: Icons.admin_panel_settings,
  ),
  AdminWebLink(
    labelKey: 'Plans',
    path: 'admin/plans',
    icon: Icons.workspace_premium_outlined,
    selectedIcon: Icons.workspace_premium,
  ),
  AdminWebLink(
    labelKey: 'Service Requests',
    path: 'admin/service-requests',
    icon: Icons.support_agent,
    selectedIcon: Icons.support_agent,
  ),
  AdminWebLink(
    labelKey: 'Upgrade Requests',
    path: 'admin/requests',
    icon: Icons.upgrade,
    selectedIcon: Icons.upgrade,
  ),
  AdminWebLink(
    labelKey: 'Market Listings',
    path: 'admin/market?status=pending',
    icon: Icons.fact_check_outlined,
    selectedIcon: Icons.fact_check,
  ),
  AdminWebLink(
    labelKey: 'Product Requests',
    path: 'admin/products',
    icon: Icons.inventory_2_outlined,
    selectedIcon: Icons.inventory_2,
  ),
  AdminWebLink(
    labelKey: 'Ad Requests',
    path: 'admin/ad-requests',
    icon: Icons.campaign_outlined,
    selectedIcon: Icons.campaign,
  ),
  AdminWebLink(
    labelKey: 'Service Listings',
    path: 'admin/services',
    icon: Icons.checklist_outlined,
    selectedIcon: Icons.checklist,
  ),
  AdminWebLink(
    labelKey: 'Tags',
    path: 'admin/tags',
    icon: Icons.label_outline,
    selectedIcon: Icons.label,
  ),
  AdminWebLink(
    labelKey: 'Extension Services',
    path: 'admin/extension/services',
    icon: Icons.category_outlined,
    selectedIcon: Icons.category,
  ),
  AdminWebLink(
    labelKey: 'Audit Logs',
    path: 'admin/audit-logs',
    icon: Icons.description_outlined,
    selectedIcon: Icons.description,
  ),
];

Future<void> showAdminWebLinks(BuildContext context) {
  return MoreNavSheet.show(
    context,
    titleKey: 'Admin Dashboard',
    links: [
      for (final link in adminWebLinks)
        MoreNavLink.web(
          labelKey: link.labelKey,
          icon: link.icon,
          selectedIcon: link.selectedIcon,
          onTap: () => link.open(),
        ),
    ],
  );
}

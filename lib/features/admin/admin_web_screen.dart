import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/fama_theme.dart';
import 'admin_web_links.dart';

/// Placeholder body for admin accounts. It deliberately does not recreate
/// admin tooling in Flutter: critical admin work remains on the desktop site,
/// exactly as the handover decisions specify.
class AdminWebScreen extends StatelessWidget {
  const AdminWebScreen({super.key, this.titleKey = 'Admin Dashboard'});

  final String titleKey;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FamaColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Text(AppStrings.tr(context, titleKey)),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            margin: const EdgeInsets.all(24),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.admin_panel_settings_outlined,
                    size: 48,
                    color: FamaColors.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppStrings.tr(
                      context,
                      'Admin tools are managed on the FAMA website',
                    ),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppStrings.tr(
                      context,
                      'Admin work is handled on the desktop website. Use the links below to open the admin dashboard.',
                    ),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () => showAdminWebLinks(context),
                    icon: const Icon(Icons.list_alt_outlined),
                    label: Text(
                      AppStrings.tr(context, 'View all admin links'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

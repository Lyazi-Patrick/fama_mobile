import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';

/// One entry in the overflow sheet used when the sidebar has more links than
/// a Material 3 bottom bar can comfortably display.
class MoreNavLink {
  const MoreNavLink({
    required this.labelKey,
    required this.icon,
    required this.onTap,
    this.selectedIcon,
    this.opensWebsite = false,
  });

  final String labelKey;
  final IconData icon;
  final IconData? selectedIcon;
  final VoidCallback onTap;
  final bool opensWebsite;

  const MoreNavLink.web({
    required this.labelKey,
    required this.icon,
    required this.onTap,
    this.selectedIcon,
  }) : opensWebsite = true;
}

/// Bottom sheet that preserves the website sidebar's labels and order for
/// overflow destinations instead of hiding them behind an unlabeled icon.
class MoreNavSheet {
  static Future<void> show(
    BuildContext context, {
    required String titleKey,
    required List<MoreNavLink> links,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.78,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      AppStrings.tr(sheetContext, titleKey),
                      style: Theme.of(sheetContext).textTheme.headlineSmall,
                    ),
                  ),
                ),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                    itemCount: links.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 2),
                    itemBuilder: (context, index) {
                      final link = links[index];
                      return ListTile(
                        leading: Icon(link.icon),
                        title: Text(AppStrings.tr(context, link.labelKey)),
                        trailing: link.opensWebsite
                            ? const Icon(Icons.open_in_new, size: 18)
                            : const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () {
                          Navigator.of(context).pop();
                          link.onTap();
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

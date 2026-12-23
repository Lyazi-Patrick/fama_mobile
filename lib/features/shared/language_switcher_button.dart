import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_settings_provider.dart';
import '../../core/theme/fama_theme.dart';

/// Compact language dropdown pill matching the FAMA website header.
class LanguageSwitcherButton extends StatelessWidget {
  const LanguageSwitcherButton({super.key, this.lightOnDark = false});

  final bool lightOnDark;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();
    final current = kSupportedLanguages.firstWhere(
      (l) => l.code == settings.languageCode,
      orElse: () => kSupportedLanguages.first,
    );

    return PopupMenuButton<String>(
      tooltip: 'Language',
      onSelected: (code) => context.read<AppSettingsProvider>().setLanguage(code),
      itemBuilder: (_) => kSupportedLanguages
          .map(
            (lang) => PopupMenuItem<String>(
              value: lang.code,
              child: Row(
                children: [
                  Text(lang.flag, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      lang.label,
                      style: TextStyle(
                        fontWeight: lang.code == current.code ? FontWeight.w700 : FontWeight.w500,
                        color: lang.code == current.code ? FamaColors.primary : FamaColors.onBackground,
                      ),
                    ),
                  ),
                  if (lang.code == current.code)
                    const Icon(Icons.check, size: 16, color: FamaColors.primary),
                ],
              ),
            ),
          )
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: lightOnDark ? Colors.white.withValues(alpha: 0.16) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: lightOnDark ? Colors.white.withValues(alpha: 0.3) : FamaColors.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(current.flag, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 4),
            Text(
              current.code.toUpperCase(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: lightOnDark ? Colors.white : FamaColors.onBackground,
              ),
            ),
            Icon(
              Icons.expand_more,
              size: 16,
              color: lightOnDark ? Colors.white70 : FamaColors.outline,
            ),
          ],
        ),
      ),
    );
  }
}

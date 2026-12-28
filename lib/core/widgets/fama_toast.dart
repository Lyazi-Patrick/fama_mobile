import 'package:flutter/material.dart';
import '../theme/fama_theme.dart';

/// Confirmation banner centered below the app bar, matching the website's
/// flash toast. Auto-dismisses after 5 seconds.
void showFamaToast(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  final overlay = Overlay.of(context);
  final media = MediaQuery.of(context);
  final surface = isError ? const Color(0xFFFEF3F2) : const Color(0xFFECF7F4);
  final accent = isError ? FamaColors.error : FamaColors.primary;
  final textColor = isError ? const Color(0xFF7A271A) : const Color(0xFF083F34);
  final icon = isError ? Icons.error_rounded : Icons.check_circle_rounded;

  final entry = OverlayEntry(
    builder: (_) => Positioned(
      // Clear the status bar and the screen's app bar with extra breathing room
      // so the top of the banner is never clipped by device chrome.
      top: media.padding.top + kToolbarHeight + 20,
      left: 16,
      right: 16,
      child: Material(
        color: Colors.transparent,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: accent.withValues(alpha: 0.35), width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x26000000),
                    blurRadius: 16,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      message,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  overlay.insert(entry);
  Future.delayed(const Duration(seconds: 5), () {
    if (entry.mounted) entry.remove();
  });
}

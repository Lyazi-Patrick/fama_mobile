import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colors and type scale copied directly from
/// stitch_fama_agricultural_platform_ui_kit/fama_agricultural_design_system/DESIGN.md
/// so every screen — generated or hand-built — looks like one app.
class FamaColors {
  // Official FAMA Uganda Brand Colors
  static const primary = Color(0xFF0C6655); // Forest Green
  static const onPrimary = Color(0xFFFFFFFF);
  static const primaryContainer = Color(0xFF004C3F); // Dark Forest Green
  static const onPrimaryContainer = Color(0xFFE2F4EE);

  static const secondary = Color(0xFFFE932C); // Amber Gold
  static const onSecondary = Color(0xFFFFFFFF);
  static const secondaryContainer = Color(0xFFFFF0E0);
  static const onSecondaryContainer = Color(0xFF6B3600);

  static const tertiary = Color(0xFF5D4037); // Earth Brown
  static const onTertiary = Color(0xFFFFFFFF);

  static const error = Color(0xFFBA1A1A);
  static const onError = Color(0xFFFFFFFF);

  static const background = Color(0xFFF9F9FF); // Clean Off-White
  static const onBackground = Color(0xFF1B1C1A);
  static const surfaceContainerLow = Color(0xFFF0F1F8);
  static const surfaceContainer = Color(0xFFE8EAF3);
  static const outline = Color(0xFF707A6C);
  static const outlineVariant = Color(0xFFCBD2C8);
}

class FamaTheme {
  static ThemeData get light {
    // "Atkinson Hyperlegible" is the closest Google Fonts match to the
    // design system's "Atkinson Hyperlegible Next" (built for readability
    // at a glance -- useful for users on budget/low-res screens).
    const headingFont = GoogleFonts.plusJakartaSans;
    const bodyFont = GoogleFonts.atkinsonHyperlegible;

    const colorScheme = ColorScheme.light(
      primary: FamaColors.primary,
      onPrimary: FamaColors.onPrimary,
      primaryContainer: FamaColors.primaryContainer,
      onPrimaryContainer: FamaColors.onPrimaryContainer,
      secondary: FamaColors.secondary,
      onSecondary: FamaColors.onSecondary,
      secondaryContainer: FamaColors.secondaryContainer,
      onSecondaryContainer: FamaColors.onSecondaryContainer,
      tertiary: FamaColors.tertiary,
      onTertiary: FamaColors.onTertiary,
      error: FamaColors.error,
      onError: FamaColors.onError,
      surface: FamaColors.background,
      onSurface: FamaColors.onBackground,
      outline: FamaColors.outline,
      outlineVariant: FamaColors.outlineVariant,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: FamaColors.background,
      textTheme: TextTheme(
        headlineLarge: headingFont(
            fontSize: 28, fontWeight: FontWeight.w700, height: 36 / 28),
        headlineMedium: headingFont(
            fontSize: 20, fontWeight: FontWeight.w600, height: 28 / 20),
        bodyLarge: bodyFont(
            fontSize: 18, fontWeight: FontWeight.w400, height: 26 / 18),
        bodyMedium: bodyFont(
            fontSize: 16, fontWeight: FontWeight.w400, height: 24 / 16),
        labelLarge: bodyFont(
            fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.1),
        labelSmall: bodyFont(fontSize: 12, fontWeight: FontWeight.w500),
      ),
      // Pill-shaped primary buttons, 56px tall -- matches DESIGN.md's
      // "Primary: Solid Fertile Green ... height of 56px for main mobile actions."
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: FamaColors.primary,
          foregroundColor: FamaColors.onPrimary,
          minimumSize: const Size.fromHeight(56),
          shape: const StadiumBorder(),
          textStyle: bodyFont(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: FamaColors.primary,
          minimumSize: const Size.fromHeight(56),
          shape: const StadiumBorder(),
          side: const BorderSide(color: FamaColors.primary, width: 2),
          textStyle: bodyFont(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      // Match the website's text inputs: white fill, gray-300 border,
      // 8px rounding, dark-green focus. No leading icons on form fields.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:
              const BorderSide(color: FamaColors.primaryContainer, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      // Matches the website sidebar's #FAF9F5 surface and #0C6655 active link.
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Color(0xFFFAF9F5),
        indicatorColor: FamaColors.primary,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: headingFont(
            fontSize: 20, fontWeight: FontWeight.w700, color: FamaColors.onBackground),
        contentTextStyle: bodyFont(
            fontSize: 15, color: FamaColors.onBackground.withValues(alpha: 0.8)),
      ),
    );
  }

  /// Dark variant for Material framework chrome (app bars, dialogs, sheets,
  /// system-drawn surfaces). IMPORTANT: most FAMA screens set their colors
  /// directly from the FamaColors constants (e.g. `FamaColors.background`)
  /// rather than reading them from Theme.of(context).colorScheme, so this
  /// dark theme will correctly re-skin default Material widgets but will
  /// NOT automatically re-skin custom-built screen backgrounds/containers/
  /// text that reference FamaColors directly -- those were designed once,
  /// for light mode. Full dark mode needs each screen migrated from static
  /// FamaColors.x colors to theme-relative colors; that's a larger,
  /// separate follow-up. This toggle and theme are real infrastructure,
  /// just not yet wired through every screen.
  static ThemeData get dark {
    const headingFont = GoogleFonts.plusJakartaSans;
    const bodyFont = GoogleFonts.atkinsonHyperlegible;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: FamaColors.primary,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      textTheme: TextTheme(
        headlineLarge: headingFont(
            fontSize: 28, fontWeight: FontWeight.w700, height: 36 / 28),
        headlineMedium: headingFont(
            fontSize: 20, fontWeight: FontWeight.w600, height: 28 / 20),
        bodyLarge: bodyFont(
            fontSize: 18, fontWeight: FontWeight.w400, height: 26 / 18),
        bodyMedium: bodyFont(
            fontSize: 16, fontWeight: FontWeight.w400, height: 24 / 16),
        labelLarge: bodyFont(
            fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.1),
        labelSmall: bodyFont(fontSize: 12, fontWeight: FontWeight.w500),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          shape: const StadiumBorder(),
          textStyle: bodyFont(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          shape: const StadiumBorder(),
          textStyle: bodyFont(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }
}

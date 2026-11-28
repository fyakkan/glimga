import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Warm, soft palette. Every text/background pair used in the app meets
/// WCAG AA (4.5:1) - contrast ratios noted next to the colours.
abstract final class AppColors {
  /// Page background: warm cream.
  static const cream = Color(0xFFFFF8EF);
  static const surface = Color(0xFFFFFFFF);

  /// Main text, 15.5:1 on cream.
  static const ink = Color(0xFF2B1D14);

  /// Secondary text, 8.0:1 on cream, 8.4:1 on white, >= 6.7:1 on all tints.
  static const inkSoft = Color(0xFF5C4A3D);

  /// Primary actions: Brezn-crust terracotta. White text 5.4:1.
  static const primary = Color(0xFFB54708);
  static const onPrimary = Color(0xFFFFFFFF);

  /// Bavarian sky blue. White text 6.4:1.
  static const blue = Color(0xFF1F5FA8);

  /// Glimmer yellow for highlights (always with [ink] text, 10.6:1).
  static const glimmer = Color(0xFFFFC94D);
  static const butter = Color(0xFFFFF1C2);

  static const success = Color(0xFF2E7D32);

  // Card tints (ink text > 12:1, inkSoft text > 6.7:1).
  static const peach = Color(0xFFFFE3CC);
  static const sky = Color(0xFFDCEBFA);
  static const mint = Color(0xFFDDF3E4);
  static const lilac = Color(0xFFECE3FA);
  static const rose = Color(0xFFFDE2E4);

  static const outline = Color(0xFFE8D9C8);
}

abstract final class AppRadius {
  static const double card = 24;
  static const double button = 20;
  static const double chip = 16;
}

/// Minimum height for every primary button (all ages, large tap targets).
const double kButtonHeight = 56;

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    secondary: AppColors.blue,
    onSecondary: Colors.white,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.inkSoft,
    outline: AppColors.outline,
  );

  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final textTheme = _textTheme(GoogleFonts.nunitoTextTheme(base.textTheme));

  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.button),
  );
  final buttonText = textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800);
  const buttonPadding = EdgeInsets.symmetric(horizontal: 24, vertical: 14);

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.cream,
    textTheme: textTheme,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.cream,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
      toolbarHeight: 64,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, kButtonHeight),
        padding: buttonPadding,
        shape: buttonShape,
        textStyle: buttonText,
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, kButtonHeight),
        padding: buttonPadding,
        shape: buttonShape,
        textStyle: buttonText,
        foregroundColor: AppColors.ink,
        side: const BorderSide(color: AppColors.inkSoft, width: 2),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        foregroundColor: AppColors.blue,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.glimmer,
      side: const BorderSide(color: AppColors.outline, width: 1.5),
      labelStyle: textTheme.titleMedium?.copyWith(color: AppColors.ink),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.chip)),
      checkmarkColor: AppColors.ink,
      showCheckmark: true,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? AppColors.onPrimary : AppColors.inkSoft,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? AppColors.primary : AppColors.outline,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: textTheme.titleMedium?.copyWith(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.chip)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.cream,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card)),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.outline, thickness: 1.5),
    iconTheme: const IconThemeData(color: AppColors.ink, size: 28),
  );
}

/// Large, friendly type scale. Body text is at least 18 sp.
TextTheme _textTheme(TextTheme t) {
  TextStyle? s(TextStyle? style, double size, FontWeight weight, {double height = 1.3}) =>
      style?.copyWith(fontSize: size, fontWeight: weight, height: height, color: AppColors.ink);

  return t.copyWith(
    displaySmall: s(t.displaySmall, 40, FontWeight.w800, height: 1.15),
    headlineLarge: s(t.headlineLarge, 34, FontWeight.w800, height: 1.15),
    headlineMedium: s(t.headlineMedium, 30, FontWeight.w800, height: 1.2),
    headlineSmall: s(t.headlineSmall, 26, FontWeight.w800, height: 1.2),
    titleLarge: s(t.titleLarge, 22, FontWeight.w800),
    titleMedium: s(t.titleMedium, 19, FontWeight.w700),
    titleSmall: s(t.titleSmall, 18, FontWeight.w700),
    bodyLarge: s(t.bodyLarge, 20, FontWeight.w400, height: 1.4),
    bodyMedium: s(t.bodyMedium, 18, FontWeight.w400, height: 1.4),
    bodySmall: s(t.bodySmall, 16, FontWeight.w600, height: 1.35),
    labelLarge: s(t.labelLarge, 18, FontWeight.w700),
    labelMedium: s(t.labelMedium, 16, FontWeight.w700),
    labelSmall: s(t.labelSmall, 15, FontWeight.w700),
  );
}

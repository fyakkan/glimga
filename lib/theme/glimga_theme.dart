import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Glimga design tokens.
///
/// Structure (spacing scale, radii, type hierarchy, card and button style)
/// follows a calm community UI kit; colours and type are Glimga's own.
/// Every text/background pair below meets WCAG AA (ratios measured).

// ---------------------------------------------------------------------------
// Colour
// ---------------------------------------------------------------------------

abstract final class GlimgaColors {
  /// Page background: warm cream.
  static const background = Color(0xFFFBF6EE);

  /// Cards, sheets.
  static const surface = Color(0xFFFFFFFF);

  /// Muted warm tile.
  static const sand = Color(0xFFF3EADB);

  /// Deep navy: main text and selected fills. 14.3:1 on cream, 15.4:1 on white.
  static const ink = Color(0xFF1B2340);

  /// Secondary text. >= 6.3:1 on every surface colour.
  static const inkSoft = Color(0xFF4B5373);

  /// Text/icons on [ink] fills. 15.4:1.
  static const onInk = Color(0xFFFFFFFF);

  /// The one warm accent. FILL ONLY, always with [ink] content (7.7:1).
  /// Never use as text or icon colour on cream (1.9:1).
  static const glimmer = Color(0xFFF2A93B);

  /// Soft accent tint (phrase hints). Ink on it: 13.1:1.
  static const glimmerSoft = Color(0xFFFCEBCB);

  /// Secondary colour: links and icons. 5.5:1 on cream, 5.9:1 on white.
  static const teal = Color(0xFF1F6F6B);

  /// Icon tiles. Ink on it: 12.8:1, teal on it: 4.9:1.
  static const tealSoft = Color(0xFFDCEEEA);

  /// Decorative borders and separators (like the kit's light separator).
  static const border = Color(0xFFE6DCCB);

  /// Boundaries that must be visible (switch off track): 3.7:1 on cream.
  static const borderStrong = Color(0xFF8A7E6C);

  static const success = Color(0xFF2E7D4F);
  static const error = Color(0xFFB3261E);

  /// Text and icons on photos (always on a [photoScrim] of at least
  /// [GlimgaPhoto.scrimUnderText] opacity, see test/photos).
  static const onPhoto = Color(0xFFFFFFFF);

  /// Base colour of the dark gradient over photos.
  static const photoScrim = Color(0xFF000000);

  /// Christmas fairy lights (decoration only, never text).
  static const lightWarm = Color(0xFFFFC85A);
  static const lightSoft = Color(0xFFFFE3A3);
}

/// Seasonal decoration settings (see features/seasonal).
abstract final class GlimgaChristmas {
  /// Fir trees behind content: pale enough that every text colour keeps
  /// WCAG AA on top of them (checked in test/seasonal).
  static const double treeOpacity = 0.10;
}

/// Dark scrims that keep white text readable on any photo.
abstract final class GlimgaPhoto {
  /// Minimum scrim opacity wherever text sits on a photo. Even on a pure
  /// white pixel this gives white text 6.2:1 (WCAG AA needs 4.5:1).
  static const double scrimUnderText = 0.62;

  /// Scrim opacity at the very bottom of a card.
  static const double scrimBottom = 0.8;

  /// Chips and round buttons floating on a photo (white on it: >= 4.5:1
  /// on a pure white pixel).
  static const double chip = 0.6;

  /// The "why now" chip and the save button background.
  static Color get chipColor => GlimgaColors.photoScrim.withValues(alpha: chip);
}

// ---------------------------------------------------------------------------
// Spacing, radii, sizes, motion
// ---------------------------------------------------------------------------

abstract final class GlimgaSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
}

abstract final class GlimgaRadius {
  /// Tooltip-style info boxes.
  static const double sm = 8;

  /// Cards, chips, secondary buttons, icon tiles.
  static const double md = 12;

  /// Full-bleed photo cards (Today deck).
  static const double lg = 22;

  /// Primary call to action.
  static const double pill = 999;
}

abstract final class GlimgaSize {
  static const double minTap = 48;
  static const double button = 56;
  static const double iconTile = 56;
  static const double icon = 24;
  static const double cardBorder = 1.5;
  static const double controlBorder = 2;
}

abstract final class GlimgaMotion {
  static const press = Duration(milliseconds: 100);
  static const standard = Duration(milliseconds: 220);
  static const double pressedOpacity = 0.6;
  static const double pressedScale = 0.97;
}

// ---------------------------------------------------------------------------
// Type: the platform font (Roboto on Android, SF Pro on iOS) for body,
// buttons and labels; Fraunces (warm serif, SIL OFL, bundled in
// assets/fonts/) for large titles only.
// ---------------------------------------------------------------------------

abstract final class GlimgaText {
  /// Bundled serif for large titles (see pubspec.yaml `fonts:`).
  static const serif = 'Fraunces';

  /// System font: no fontFamily, so each platform uses its own.
  static TextStyle _f(double size, FontWeight weight, {double height = 1.3, double spacing = 0}) => TextStyle(
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: spacing,
        color: GlimgaColors.ink,
      );

  static TextStyle _serif(double size, FontWeight weight, {double height = 1.15, double spacing = 0}) =>
      _f(size, weight, height: height, spacing: spacing).copyWith(fontFamily: serif);

  /// Onboarding hero title.
  static final display = _serif(40, FontWeight.w600, height: 1.08, spacing: -0.5);

  /// Page titles, greeting, secret title.
  static final headline = _serif(32, FontWeight.w600, height: 1.12, spacing: -0.4);

  /// Section and sheet titles.
  static final title = _serif(24, FontWeight.w600, height: 1.18, spacing: -0.2);

  /// Titles on a photo card (white on the scrim).
  static final photoTitle = _serif(26, FontWeight.w700, height: 1.15, spacing: -0.2).copyWith(color: GlimgaColors.onPhoto);

  /// Meta text on a photo card (white on the scrim).
  static final photoMeta = _f(16, FontWeight.w600, height: 1.3).copyWith(color: GlimgaColors.onPhoto);

  /// Card titles.
  static final cardTitle = _serif(22, FontWeight.w600, height: 1.2);

  /// Top bar titles, sub-sections.
  static final navTitle = _f(20, FontWeight.w700, height: 1.2);

  /// Buttons, chips, tile labels.
  static final label = _f(18, FontWeight.w700, height: 1.25);

  static final bodyLarge = _f(18, FontWeight.w400, height: 1.4);
  static final body = _f(16, FontWeight.w400, height: 1.5);

  /// Small meta lines (never smaller than 16).
  static final meta = _f(16, FontWeight.w600, height: 1.3);

  static TextTheme textTheme() => TextTheme(
        displaySmall: display,
        headlineMedium: headline,
        headlineSmall: title,
        titleLarge: navTitle,
        titleMedium: label,
        titleSmall: meta,
        bodyLarge: bodyLarge,
        bodyMedium: body,
        bodySmall: meta,
        labelLarge: label,
        labelMedium: meta,
        labelSmall: meta,
      );
}

// ---------------------------------------------------------------------------
// Interaction: iOS-style on both platforms
// ---------------------------------------------------------------------------

/// Bouncing scroll everywhere, no Android stretch/glow.
///
/// Always-scrollable so pull-to-refresh and the bounce work even when the
/// content fits on screen.
class GlimgaScrollBehavior extends MaterialScrollBehavior {
  const GlimgaScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) =>
      child;
}

const _noOverlay = WidgetStatePropertyAll<Color>(Colors.transparent);

ThemeData buildGlimgaTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: GlimgaColors.ink,
    onPrimary: GlimgaColors.onInk,
    secondary: GlimgaColors.teal,
    onSecondary: GlimgaColors.onInk,
    tertiary: GlimgaColors.glimmer,
    onTertiary: GlimgaColors.ink,
    error: GlimgaColors.error,
    onError: GlimgaColors.onInk,
    surface: GlimgaColors.surface,
    onSurface: GlimgaColors.ink,
    onSurfaceVariant: GlimgaColors.inkSoft,
    outline: GlimgaColors.border,
  );
  final text = GlimgaText.textTheme();
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(GlimgaRadius.md));
  const buttonSize = Size(GlimgaSize.minTap, GlimgaSize.button);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: GlimgaColors.background,
    canvasColor: GlimgaColors.background,
    textTheme: text,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    // No ripple, splash or hover highlight anywhere.
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    focusColor: Colors.transparent,
    // iOS-style page transitions on both platforms (without faking the
    // platform globally).
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    cupertinoOverrideTheme: const CupertinoThemeData(primaryColor: GlimgaColors.ink),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        overlayColor: _noOverlay,
        minimumSize: const WidgetStatePropertyAll(buttonSize),
        shape: WidgetStatePropertyAll(buttonShape),
        textStyle: WidgetStatePropertyAll(GlimgaText.label),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ButtonStyle(
        overlayColor: _noOverlay,
        minimumSize: const WidgetStatePropertyAll(buttonSize),
        shape: WidgetStatePropertyAll(buttonShape),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        overlayColor: _noOverlay,
        minimumSize: const WidgetStatePropertyAll(buttonSize),
        shape: WidgetStatePropertyAll(buttonShape),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        overlayColor: _noOverlay,
        minimumSize: const WidgetStatePropertyAll(Size(GlimgaSize.minTap, GlimgaSize.minTap)),
        foregroundColor: const WidgetStatePropertyAll(GlimgaColors.teal),
        textStyle: WidgetStatePropertyAll(GlimgaText.label),
      ),
    ),
    iconButtonTheme: const IconButtonThemeData(
      style: ButtonStyle(
        overlayColor: _noOverlay,
        minimumSize: WidgetStatePropertyAll(Size(GlimgaSize.minTap, GlimgaSize.minTap)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: GlimgaColors.surface,
      selectedColor: GlimgaColors.ink,
      labelStyle: GlimgaText.label,
      side: const BorderSide(color: GlimgaColors.border, width: GlimgaSize.controlBorder),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(GlimgaRadius.md)),
      pressElevation: 0,
    ),
    listTileTheme: const ListTileThemeData(
      selectedTileColor: Colors.transparent,
      tileColor: Colors.transparent,
      iconColor: GlimgaColors.ink,
      textColor: GlimgaColors.ink,
    ),
    switchTheme: SwitchThemeData(
      overlayColor: _noOverlay,
      thumbColor: const WidgetStatePropertyAll(GlimgaColors.onInk),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? GlimgaColors.ink : GlimgaColors.borderStrong,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: GlimgaColors.ink,
      contentTextStyle: GlimgaText.label.copyWith(color: GlimgaColors.onInk),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(GlimgaRadius.md)),
      elevation: 0,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: GlimgaColors.background,
      showDragHandle: true,
      dragHandleColor: GlimgaColors.borderStrong,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(GlimgaSpace.xl)),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: GlimgaColors.background,
      foregroundColor: GlimgaColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: GlimgaText.navTitle,
    ),
    dividerTheme: const DividerThemeData(color: GlimgaColors.border, thickness: 1.5, space: 1.5),
    iconTheme: const IconThemeData(color: GlimgaColors.ink, size: GlimgaSize.icon),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: GlimgaColors.ink),
  );
}

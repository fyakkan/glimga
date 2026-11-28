import 'package:flutter/widgets.dart';

/// Material 3 window size classes.
enum WindowSize {
  /// < 600 dp: phones in portrait.
  compact,

  /// 600-840 dp: small tablets, tablets in portrait, large phones landscape.
  medium,

  /// > 840 dp: tablets in landscape.
  expanded,
}

abstract final class Breakpoints {
  static const double medium = 600;
  static const double expanded = 840;

  /// Below this width we treat the phone as "small" and tighten spacing.
  static const double smallPhone = 360;

  static WindowSize of(double width) {
    if (width < medium) return WindowSize.compact;
    if (width <= expanded) return WindowSize.medium;
    return WindowSize.expanded;
  }
}

extension ResponsiveContext on BuildContext {
  Size get screenSize => MediaQuery.sizeOf(this);

  WindowSize get windowSize => Breakpoints.of(screenSize.width);

  bool get isCompact => windowSize == WindowSize.compact;

  bool get isSmallPhone => screenSize.width < Breakpoints.smallPhone;

  /// Horizontal page padding.
  double get gutter => switch (windowSize) {
        WindowSize.compact => isSmallPhone ? 12 : 16,
        WindowSize.medium => 24,
        WindowSize.expanded => 32,
      };

  /// Vertical gap between sections.
  double get sectionGap => switch (windowSize) {
        WindowSize.compact => 20,
        WindowSize.medium => 24,
        WindowSize.expanded => 28,
      };
}

/// Centres [child] and caps its width so tablet layouts are never just a
/// stretched phone UI. Adds the responsive gutter on both sides.
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = 720,
    this.padGutter = true,
  });

  final Widget child;
  final double maxWidth;
  final bool padGutter;

  @override
  Widget build(BuildContext context) {
    final gutter = padGutter ? context.gutter : 0.0;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth + gutter * 2),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: gutter),
          child: child,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../theme/glimga_theme.dart';

/// Opens a bottom sheet that behaves like iOS: dragging down on the content
/// (when it is scrolled to the top) pulls the whole sheet down, and letting
/// go past the middle closes it.
///
/// Sheets use [ClampingScrollPhysics] (full pages keep the global bouncing
/// physics). The content is handed a [ScrollController] that it must attach
/// to its single scroll view.
Future<T?> showGlimgaSheet<T>(
  BuildContext context, {
  required Widget Function(BuildContext context, ScrollController controller) builder,
  double size = 0.9,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: size,
      maxChildSize: size,
      // Dragging to 0 (or releasing below half) closes the modal sheet.
      minChildSize: 0,
      snap: true,
      builder: builder,
    ),
  );
}

/// Standard sheet body: clamping scroll, centred and width-capped content.
class GlimgaSheetBody extends StatelessWidget {
  const GlimgaSheetBody({
    super.key,
    required this.controller,
    required this.child,
    this.maxWidth = 600,
  });

  final ScrollController controller;
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: controller,
      // Deliberate override of the global bouncing physics: sheets clamp so
      // a downward drag at the top moves the sheet, not the content.
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(GlimgaSpace.xl, 0, GlimgaSpace.xl, GlimgaSpace.xl),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      ),
    );
  }
}

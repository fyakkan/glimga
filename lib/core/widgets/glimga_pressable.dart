import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../theme/glimga_theme.dart';

/// iOS-style press feedback for every custom tappable: the child dims to
/// ~0.6 opacity (and scales to 0.97) for ~100 ms while pressed. No ripple.
///
/// Guarantees a 48 dp minimum tap target and button semantics.
class GlimgaPressable extends StatefulWidget {
  const GlimgaPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.haptic = false,
    this.scale = true,
    this.semanticLabel,
    this.selected,
    this.minSize = GlimgaSize.minTap,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Selection click on tap (use for the main buttons).
  final bool haptic;
  final bool scale;
  final String? semanticLabel;
  final bool? selected;
  final double minSize;

  @override
  State<GlimgaPressable> createState() => _GlimgaPressableState();
}

class _GlimgaPressableState extends State<GlimgaPressable> {
  bool _pressed = false;

  bool get _enabled => widget.onTap != null || widget.onLongPress != null;

  void _setPressed(bool value) {
    if (_pressed != value && mounted) setState(() => _pressed = value);
  }

  void _handleTap() {
    final onTap = widget.onTap;
    if (onTap == null) return;
    if (widget.haptic) unawaited(HapticFeedback.selectionClick());
    onTap();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final opacity = !_enabled ? 0.4 : (_pressed ? GlimgaMotion.pressedOpacity : 1.0);
    final scale = (_pressed && widget.scale && !reduceMotion) ? GlimgaMotion.pressedScale : 1.0;

    return Semantics(
      button: true,
      enabled: _enabled,
      selected: widget.selected,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? (_) => _setPressed(true) : null,
        onTapUp: _enabled ? (_) => _setPressed(false) : null,
        onTapCancel: _enabled ? () => _setPressed(false) : null,
        onTap: widget.onTap == null ? null : _handleTap,
        onLongPress: widget.onLongPress,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: widget.minSize, minHeight: widget.minSize),
          child: AnimatedOpacity(
            opacity: opacity,
            duration: GlimgaMotion.press,
            curve: Curves.easeOut,
            child: AnimatedScale(
              scale: scale,
              duration: GlimgaMotion.press,
              curve: Curves.easeOut,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

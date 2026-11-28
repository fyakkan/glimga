import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../theme/glimga_theme.dart';

/// Gentle shimmer in theme colours over [SkeletonBox] placeholders.
/// Static (no animation) when the system asks to reduce motion. Shimmers
/// for a few seconds, then rests: a slow network should not mean an
/// endlessly moving screen (and it lets tests settle).
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, required this.child, this.semanticLabel});

  final Widget child;

  /// Read by screen readers instead of the placeholder shapes.
  final String? semanticLabel;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  static const _cycles = 6;
  bool _done = false;

  late final AnimationController _ctl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final ticking = TickerMode.valuesOf(context).enabled;
    if (reduce || !ticking) {
      _ctl.stop();
    } else if (!_ctl.isAnimating && !_done) {
      unawaited(_ctl.repeat(count: _cycles).whenComplete(() => _done = true));
    }
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.semanticLabel ?? AppStrings.of(context).loading,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _ctl,
          child: widget.child,
          builder: (context, child) {
            final t = _ctl.value * 3 - 1; // -1 .. 2
            return ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: (rect) => LinearGradient(
                begin: Alignment(t - 1, -0.3),
                end: Alignment(t + 1, 0.3),
                colors: const [GlimgaColors.sand, GlimgaColors.glimmerSoft, GlimgaColors.sand],
                stops: const [0.25, 0.5, 0.75],
              ).createShader(rect),
              child: child,
            );
          },
        ),
      ),
    );
  }
}

/// One placeholder block (text line, image, button).
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, required this.height, this.radius = GlimgaRadius.sm});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        width: width ?? double.infinity,
        height: height,
        decoration: BoxDecoration(color: GlimgaColors.sand, borderRadius: BorderRadius.circular(radius)),
      );
}

/// A few lines of text-shaped placeholders.
class SkeletonLines extends StatelessWidget {
  const SkeletonLines({super.key, this.lines = 3, this.lineHeight = 16});

  final int lines;
  final double lineHeight;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < lines; i++) ...[
            if (i > 0) const SizedBox(height: GlimgaSpace.sm),
            FractionallySizedBox(
              widthFactor: i == lines - 1 && lines > 1 ? 0.6 : 1,
              child: SkeletonBox(height: lineHeight),
            ),
          ],
        ],
      );
}

/// Card-shaped placeholder: optional image band, then text lines.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key, this.height, this.imageHeight = 0, this.lines = 3});

  final double? height;
  final double imageHeight;
  final int lines;

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        decoration: BoxDecoration(
          color: GlimgaColors.surface,
          borderRadius: BorderRadius.circular(GlimgaRadius.md),
          border: Border.all(color: GlimgaColors.border, width: GlimgaSize.cardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: Skeleton(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (imageHeight > 0) SkeletonBox(height: imageHeight, radius: 0),
              Padding(
                padding: const EdgeInsets.all(GlimgaSpace.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        SkeletonBox(width: 44, height: 44, radius: GlimgaRadius.md),
                        SizedBox(width: GlimgaSpace.md),
                        Expanded(child: SkeletonBox(height: 16)),
                      ],
                    ),
                    const SizedBox(height: GlimgaSpace.lg),
                    const SkeletonBox(height: 24),
                    const SizedBox(height: GlimgaSpace.md),
                    SkeletonLines(lines: lines),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

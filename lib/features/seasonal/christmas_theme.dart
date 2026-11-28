import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/glimga_theme.dart';
import '../suggestions/suggestions_controller.dart';

/// 20 November to 6 January (inclusive): the app wears its Christmas look.
bool isChristmasThemeDate(DateTime d) =>
    (d.month == 11 && d.day >= 20) || d.month == 12 || (d.month == 1 && d.day <= 6);

/// On by date, or forced on/off by the hidden demo switch.
final christmasThemeProvider = Provider<bool>((ref) {
  return switch (ref.watch(demoProvider.select((d) => d.theme))) {
    ThemePreset.christmasOn => true,
    ThemePreset.christmasOff => false,
    null => isChristmasThemeDate(ref.watch(effectiveNowProvider)),
  };
});

/// Extra space at the top of Today for the hanging baubles (only while the
/// theme is on), so they never overlap the greeting or the filter button.
const double christmasBaubleBand = 28;

/// Behind every page: a string of softly twinkling fairy lights along the
/// top edge, stylised fir trees in the bottom corners and (on Today) a few
/// baubles. Drawn in code, never takes taps, sits behind all content.
class ChristmasBackdrop extends ConsumerStatefulWidget {
  const ChristmasBackdrop({super.key, this.baubles = false});

  final bool baubles;

  @override
  ConsumerState<ChristmasBackdrop> createState() => _ChristmasBackdropState();
}

class _ChristmasBackdropState extends ConsumerState<ChristmasBackdrop> with SingleTickerProviderStateMixin {
  // Created eagerly: a lazy controller would first be built in dispose()
  // when the theme is off, which is unsafe.
  late final AnimationController _twinkle;

  @override
  void initState() {
    super.initState();
    _twinkle = AnimationController(vsync: this, duration: const Duration(seconds: 4));
  }

  @override
  void dispose() {
    _twinkle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(christmasThemeProvider)) {
      if (_twinkle.isAnimating) _twinkle.stop();
      return const SizedBox.shrink();
    }
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      if (_twinkle.isAnimating) _twinkle.stop();
    } else if (!_twinkle.isAnimating) {
      _twinkle.repeat();
    }
    final top = MediaQuery.paddingOf(context).top;
    return IgnorePointer(
      key: const Key('christmas-backdrop'),
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: Stack(
            fit: StackFit.expand,
            children: [
              const Positioned.fill(child: CustomPaint(painter: FirTreesPainter())),
              Positioned.fill(
                child: CustomPaint(
                  painter: FairyLightsPainter(
                    twinkle: reduceMotion ? null : _twinkle,
                    topInset: top,
                    baubles: widget.baubles,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small string of lights along the top edge of the bottom bar.
class NavBarLights extends ConsumerStatefulWidget {
  const NavBarLights({super.key});

  @override
  ConsumerState<NavBarLights> createState() => _NavBarLightsState();
}

class _NavBarLightsState extends ConsumerState<NavBarLights> with SingleTickerProviderStateMixin {
  // Created eagerly: a lazy controller would first be built in dispose()
  // when the theme is off, which is unsafe.
  late final AnimationController _twinkle;

  @override
  void initState() {
    super.initState();
    _twinkle = AnimationController(vsync: this, duration: const Duration(seconds: 5));
  }

  @override
  void dispose() {
    _twinkle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(christmasThemeProvider)) return const SizedBox.shrink();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      if (_twinkle.isAnimating) _twinkle.stop();
    } else if (!_twinkle.isAnimating) {
      _twinkle.repeat();
    }
    return IgnorePointer(
      key: const Key('christmas-nav-lights'),
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            size: const Size(double.infinity, 10),
            painter: _NavLightsPainter(twinkle: reduceMotion ? null : _twinkle),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Painters
// ---------------------------------------------------------------------------

/// Brightness 0.45 .. 1 for bulb [i] at animation value [t] (or a calm
/// fixed value without animation).
double _bulbGlow(int i, double? t) {
  if (t == null) return 0.8;
  final phase = (i * 0.37) % 1.0;
  return 0.45 + 0.55 * (0.5 + 0.5 * math.sin((t + phase) * 2 * math.pi));
}

class FairyLightsPainter extends CustomPainter {
  FairyLightsPainter({required this.twinkle, required this.topInset, required this.baubles})
      : super(repaint: twinkle);

  final Animation<double>? twinkle;
  final double topInset;
  final bool baubles;

  static const _bulbColors = [GlimgaColors.lightWarm, GlimgaColors.glimmer, GlimgaColors.lightWarm, GlimgaColors.lightSoft];

  /// The wire: a gentle sag from the status bar down to just below it.
  Offset _wire(Size size, double u) {
    final start = topInset - 10;
    const sag = 14.0;
    return Offset(-8 + u * (size.width + 16), start + sag * 4 * u * (1 - u));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0) return;
    final t = twinkle?.value;
    final wire = Path();
    for (var i = 0; i <= 40; i++) {
      final p = _wire(size, i / 40);
      i == 0 ? wire.moveTo(p.dx, p.dy) : wire.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      wire,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = GlimgaColors.ink.withValues(alpha: 0.22),
    );

    if (baubles) _paintBaubles(canvas, size);

    final count = math.max(6, (size.width / 46).round());
    for (var i = 1; i < count; i++) {
      final p = _wire(size, i / count) + const Offset(0, 4);
      final glow = _bulbGlow(i, t);
      final color = _bulbColors[i % _bulbColors.length];
      canvas.drawCircle(
        p,
        10,
        Paint()
          ..shader = RadialGradient(
            colors: [color.withValues(alpha: 0.45 * glow), color.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: p, radius: 10)),
      );
      canvas.drawOval(
        Rect.fromCenter(center: p, width: 6, height: 8),
        Paint()..color = Color.lerp(GlimgaColors.glimmer, color, glow) ?? color,
      );
    }
  }

  void _paintBaubles(Canvas canvas, Size size) {
    // Three baubles on short threads; their lowest point stays inside the
    // extra band Today reserves (christmasBaubleBand).
    const spots = [(0.24, 8.0, GlimgaColors.glimmer), (0.52, 14.0, GlimgaColors.teal), (0.8, 6.0, GlimgaColors.glimmer)];
    for (final (u, thread, color) in spots) {
      final hook = _wire(size, u);
      final center = hook + Offset(0, thread + 9);
      canvas.drawLine(
        hook,
        center - const Offset(0, 9),
        Paint()
          ..strokeWidth = 1
          ..color = GlimgaColors.ink.withValues(alpha: 0.35),
      );
      canvas.drawRect(
        Rect.fromCenter(center: center - const Offset(0, 9), width: 5, height: 3),
        Paint()..color = GlimgaColors.borderStrong,
      );
      final ball = Rect.fromCircle(center: center, radius: 8);
      canvas.drawCircle(center, 8, Paint()..color = color);
      canvas.save();
      canvas.clipPath(Path()..addOval(ball));
      final stripe = Paint()..color = GlimgaColors.surface.withValues(alpha: 0.55);
      canvas.drawRect(Rect.fromLTWH(ball.left, center.dy - 3, ball.width, 1.6), stripe);
      canvas.drawRect(Rect.fromLTWH(ball.left, center.dy + 2, ball.width, 1.6), stripe);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(FairyLightsPainter old) => old.topInset != topInset || old.baubles != baubles;
}

/// Two stylised firs rising from the bottom corners, partly cut off by
/// the screen edge, in a pale teal so content on top stays readable.
class FirTreesPainter extends CustomPainter {
  const FirTreesPainter();

  void _tree(Canvas canvas, double centerX, double bottom, double height) {
    final paint = Paint()..color = GlimgaColors.teal.withValues(alpha: GlimgaChristmas.treeOpacity);
    final w = height * 0.62;
    // Three overlapping tiers, widest at the bottom.
    for (var tier = 0; tier < 3; tier++) {
      final tierBottom = bottom - height * 0.12 - tier * height * 0.24;
      final tierHeight = height * 0.42;
      final tierWidth = w * (1 - tier * 0.22);
      canvas.drawPath(
        Path()
          ..moveTo(centerX, tierBottom - tierHeight)
          ..lineTo(centerX + tierWidth / 2, tierBottom)
          ..lineTo(centerX - tierWidth / 2, tierBottom)
          ..close(),
        paint,
      );
    }
    canvas.drawRect(Rect.fromLTWH(centerX - height * 0.05, bottom - height * 0.13, height * 0.1, height * 0.13), paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.height <= 0) return;
    final h = math.min(220.0, size.height * 0.28);
    _tree(canvas, 18, size.height + 6, h);
    _tree(canvas, size.width - 10, size.height + 10, h * 0.8);
  }

  @override
  bool shouldRepaint(FirTreesPainter old) => false;
}

class _NavLightsPainter extends CustomPainter {
  _NavLightsPainter({required this.twinkle}) : super(repaint: twinkle);

  final Animation<double>? twinkle;

  @override
  void paint(Canvas canvas, Size size) {
    final t = twinkle?.value;
    canvas.drawLine(
      Offset.zero,
      Offset(size.width, 0),
      Paint()
        ..strokeWidth = 1
        ..color = GlimgaColors.ink.withValues(alpha: 0.18),
    );
    final count = math.max(6, (size.width / 34).round());
    for (var i = 0; i < count; i++) {
      final x = (i + 0.5) * size.width / count;
      final p = Offset(x, 4);
      final glow = _bulbGlow(i, t);
      final color = i.isEven ? GlimgaColors.glimmer : GlimgaColors.lightWarm;
      canvas.drawCircle(p, 6, Paint()..color = color.withValues(alpha: 0.25 * glow));
      canvas.drawCircle(p, 2.5, Paint()..color = color.withValues(alpha: 0.55 + 0.45 * glow));
    }
  }

  @override
  bool shouldRepaint(_NavLightsPainter old) => false;
}

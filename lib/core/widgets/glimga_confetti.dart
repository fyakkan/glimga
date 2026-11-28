import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';

import '../../theme/glimga_theme.dart';

/// Celebration burst: drawn stars in theme colours (no emoji). The amount
/// scales with [GlimgaConfettiController.burst]'s strength. Skipped when
/// the system asks to reduce motion.
class GlimgaConfettiController extends ChangeNotifier {
  final ConfettiController inner = ConfettiController(duration: const Duration(milliseconds: 500));
  int particles = 12;

  /// [strength] 0..1: 0 = small (skip), 1 = biggest smile.
  void burst(double strength) {
    particles = (8 + strength.clamp(0.0, 1.0) * 32).round();
    notifyListeners();
    inner.play();
  }

  @override
  void dispose() {
    inner.dispose();
    super.dispose();
  }
}

class GlimgaConfetti extends StatelessWidget {
  const GlimgaConfetti({super.key, required this.controller});

  final GlimgaConfettiController controller;

  static Path _star(Size size) {
    const points = 5;
    final outer = size.width / 2;
    final inner = outer / 2.4;
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? outer : inner;
      final a = math.pi / points * i - math.pi / 2;
      final p = Offset(outer + r * math.cos(a), outer + r * math.sin(a));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path..close();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return const SizedBox.shrink();
    return IgnorePointer(
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => ConfettiWidget(
          confettiController: controller.inner,
          blastDirectionality: BlastDirectionality.explosive,
          numberOfParticles: controller.particles,
          emissionFrequency: 0.35,
          gravity: 0.25,
          maxBlastForce: 28,
          minBlastForce: 10,
          minimumSize: const Size(12, 12),
          maximumSize: const Size(22, 22),
          colors: const [
            GlimgaColors.glimmer,
            GlimgaColors.ink,
            GlimgaColors.teal,
            GlimgaColors.success,
          ],
          createParticlePath: _star,
        ),
      ),
    );
  }
}

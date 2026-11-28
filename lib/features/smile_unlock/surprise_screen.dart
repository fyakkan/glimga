import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/responsive.dart';
import '../../core/widgets/glimga_confetti.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import '../bingo/bingo_card.dart';
import 'event_of_day_card.dart';
import 'smile_unlock_panel.dart';
import 'surprise_state.dart';

/// Surprise tab: smile (or skip) to unlock Bingo of the day and Event of
/// the day. The unlock lasts for the day.
class SurpriseScreen extends ConsumerStatefulWidget {
  const SurpriseScreen({super.key});

  @override
  ConsumerState<SurpriseScreen> createState() => _SurpriseScreenState();
}

class _SurpriseScreenState extends ConsumerState<SurpriseScreen> {
  final _confetti = GlimgaConfettiController();

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  void _celebrateBingo(BingoCelebration c) {
    final s = AppStrings.of(context);
    final full = c == BingoCelebration.fullCard;
    _confetti.burst(full ? 1 : 0.5);
    showGlimgaToast(context, full ? s.bingoFull : s.bingoLine, icon: GlimgaIcons.sparkle);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final unlocked = ref.watch(surpriseUnlockedTodayProvider);
    // Celebrate every unlock (smile, skip or demo "force"): bigger smile,
    // more confetti.
    ref.listen(surpriseUnlockProvider, (prev, next) {
      if (next.dateKey != null && prev?.dateKey != next.dateKey) _confetti.burst(next.strength);
    });

    return SafeArea(
      child: Stack(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              // Two columns only when each column is wide enough for a 3x3
              // bingo (portrait tablets stack instead).
              final wide = constraints.maxWidth >= Breakpoints.expanded;
              return SingleChildScrollView(
                padding: const EdgeInsets.only(top: GlimgaSpace.lg, bottom: GlimgaSpace.xxxl),
                child: ResponsiveCenter(
                  maxWidth: unlocked && wide ? 1100 : 600,
                  child: unlocked
                      ? _UnlockedView(wide: wide, onCelebrate: _celebrateBingo)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Semantics(header: true, child: Text(s.surpriseTitle, style: GlimgaText.display)),
                            const SizedBox(height: GlimgaSpace.lg),
                            Text(s.surpriseIntro, style: GlimgaText.bodyLarge),
                            const SizedBox(height: GlimgaSpace.xl),
                            SmileUnlockPanel(
                              onUnlocked: (strength) =>
                                  unawaited(ref.read(surpriseUnlockProvider.notifier).unlock(strength: strength)),
                            ),
                          ],
                        ),
                ),
              );
            },
          ),
          Align(alignment: Alignment.topCenter, child: GlimgaConfetti(controller: _confetti)),
        ],
      ),
    );
  }
}

class _UnlockedView extends StatelessWidget {
  const _UnlockedView({required this.wide, required this.onCelebrate});

  final bool wide;
  final void Function(BingoCelebration) onCelebrate;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final header = Row(
      children: [
        const IconTile(icon: GlimgaIcons.sparkle, size: 56, background: GlimgaColors.glimmer),
        const SizedBox(width: GlimgaSpace.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text(s.unlockedTitle, style: GlimgaText.headline)),
              Text(s.unlockedBody, style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft)),
            ],
          ),
        ),
      ],
    );
    final bingo = BingoCardView(onCelebrate: onCelebrate);
    const event = EventOfDayCard();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const SizedBox(height: GlimgaSpace.xl),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(flex: 5, child: event),
              const SizedBox(width: GlimgaSpace.xxl),
              Expanded(flex: 6, child: bingo),
            ],
          )
        else ...[
          event,
          const Separator(),
          bingo,
        ],
      ],
    );
  }
}

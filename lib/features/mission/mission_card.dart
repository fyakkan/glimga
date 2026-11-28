import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/glimga_confetti.dart';
import '../../core/widgets/content_gate.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import '../settings/settings_controller.dart';
import 'mission_state.dart';

/// Compact "Tiny mission" card on Today: one small good deed per day, a
/// Done button and a calm streak line (never guilt about missed days).
class MissionCard extends ConsumerStatefulWidget {
  const MissionCard({super.key});

  @override
  ConsumerState<MissionCard> createState() => _MissionCardState();
}

class _MissionCardState extends ConsumerState<MissionCard> {
  final _confetti = GlimgaConfettiController();

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  Future<void> _done(String missionId) async {
    unawaited(HapticFeedback.mediumImpact());
    _confetti.burst(0.3);
    await ref.read(missionLogProvider.notifier).markDone(missionId);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final today = ref.watch(missionTodayProvider);
    // Loading: skeleton. No missions at all, or a content error (the deck
    // above already offers "Try again"): show nothing rather than an empty
    // card – Today has plenty else to show.
    if (today == null) {
      return const ContentGate(
        showError: false,
        loading: SkeletonCard(key: Key('mission-loading'), lines: 2),
        child: SizedBox.shrink(),
      );
    }
    final language = ref.watch(settingsProvider.select((st) => st.language));

    final streakText = today.streak > 0 ? s.missionStreak(today.streak) : s.missionHintFresh;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        GlimgaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const IconTile(icon: GlimgaIcons.mission, size: 44, background: GlimgaColors.glimmerSoft),
                  const SizedBox(width: GlimgaSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(header: true, child: Text(s.missionTitle, style: GlimgaText.navTitle)),
                        const SizedBox(height: 2),
                        MetaRow(
                          key: const Key('mission-streak'),
                          icon: today.streak > 0 ? GlimgaIcons.streak : GlimgaIcons.sparkle,
                          text: streakText,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GlimgaSpace.md),
              Text(today.mission.text.resolve(language), style: GlimgaText.bodyLarge),
              const SizedBox(height: GlimgaSpace.lg),
              AnimatedSwitcher(
                duration: GlimgaMotion.standard,
                child: today.done
                    ? Semantics(
                        key: const Key('mission-done'),
                        liveRegion: true,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: GlimgaSpace.md),
                          child: MetaRow(
                            icon: GlimgaIcons.done,
                            text: s.missionDoneState,
                            color: GlimgaColors.success,
                          ),
                        ),
                      )
                    : GlimgaButton(
                        key: const Key('mission-done-button'),
                        label: s.missionDone,
                        icon: GlimgaIcons.check,
                        kind: GlimgaButtonKind.secondary,
                        onPressed: () => unawaited(_done(today.mission.id)),
                      ),
              ),
            ],
          ),
        ),
        Positioned.fill(
          child: Align(alignment: Alignment.bottomCenter, child: GlimgaConfetti(controller: _confetti)),
        ),
      ],
    );
  }
}

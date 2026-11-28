import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/responsive.dart';
import '../../core/widgets/glimga_confetti.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import 'secret_of_day_card.dart';
import 'smile_unlock_panel.dart';
import 'surprise_state.dart';

/// Surprise tab: smile (or skip) to unlock the Munich secret of the day.
/// The unlock lasts for the day.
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
              return SingleChildScrollView(
                padding: const EdgeInsets.only(top: GlimgaSpace.lg, bottom: GlimgaSpace.xxxl),
                child: ResponsiveCenter(
                  maxWidth: 600,
                  child: unlocked
                      ? const _UnlockedView()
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

class _UnlockedView extends ConsumerWidget {
  const _UnlockedView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    // Strength 0 = unlocked with Skip; > 0 = a real smile (or demo).
    final smiled = ref.watch(surpriseUnlockProvider.select((u) => u.strength > 0));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const IconTile(icon: GlimgaIcons.smile, size: 56, background: GlimgaColors.glimmer),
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
        ),
        const SizedBox(height: GlimgaSpace.xl),
        Text(
          smiled ? s.unlockedBySmile : s.todaysSecretIntro,
          key: const Key('secret-intro'),
          style: GlimgaText.navTitle,
        ),
        const SizedBox(height: GlimgaSpace.md),
        const FadeSlideIn(child: SecretOfDayCard()),
      ],
    );
  }
}

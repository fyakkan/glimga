import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/glimga_pressable.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../data/models/content_items.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import '../settings/settings_controller.dart';
import '../smile_unlock/surprise_state.dart';

/// 3x3 Munich Bingo of the day. Tap to check off; state is stored per date.
class BingoCardView extends ConsumerWidget {
  const BingoCardView({super.key, required this.onCelebrate});

  final void Function(BingoCelebration celebration) onCelebrate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final card = ref.watch(bingoCardProvider);
    final checked = ref.watch(bingoCheckedProvider);
    final language = ref.watch(settingsProvider.select((x) => x.language));
    final done = card.where((i) => checked.contains(i.id)).length;

    Future<void> toggle(BingoItem item) async {
      final result = await ref.read(bingoCheckedProvider.notifier).toggle(item.id);
      if (result != BingoCelebration.none) onCelebrate(result);
    }

    Widget tile(BingoItem item) => _BingoTile(
          text: item.text.resolve(language),
          checked: checked.contains(item.id),
          onTap: () => unawaited(toggle(item)),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(s.bingoTitle),
        Text(s.bingoHint, style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft)),
        const SizedBox(height: GlimgaSpace.sm),
        MetaRow(icon: GlimgaIcons.grid, text: s.bingoProgress(done, card.length), color: GlimgaColors.teal),
        const SizedBox(height: GlimgaSpace.md),
        for (var row = 0; row * 3 < card.length; row++) ...[
          if (row > 0) const SizedBox(height: GlimgaSpace.sm),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var col = 0; col < 3; col++) ...[
                  if (col > 0) const SizedBox(width: GlimgaSpace.sm),
                  Expanded(
                    child: row * 3 + col < card.length ? tile(card[row * 3 + col]) : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _BingoTile extends StatelessWidget {
  const _BingoTile({required this.text, required this.checked, required this.onTap});

  final String text;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = checked ? GlimgaColors.onInk : GlimgaColors.ink;
    return GlimgaPressable(
      onTap: onTap,
      selected: checked,
      semanticLabel: text,
      child: ExcludeSemantics(
        child: AnimatedContainer(
          duration: GlimgaMotion.standard,
          constraints: const BoxConstraints(minHeight: 104),
          padding: const EdgeInsets.all(GlimgaSpace.sm),
          decoration: BoxDecoration(
            color: checked ? GlimgaColors.ink : GlimgaColors.surface,
            borderRadius: BorderRadius.circular(GlimgaRadius.md),
            border: Border.all(
              color: checked ? GlimgaColors.ink : GlimgaColors.border,
              width: GlimgaSize.controlBorder,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                checked ? GlimgaIcons.check : GlimgaIcons.face,
                size: 22,
                color: checked ? GlimgaColors.glimmer : GlimgaColors.inkSoft,
              ),
              const SizedBox(height: GlimgaSpace.xs),
              Text(
                text,
                textAlign: TextAlign.center,
                style: GlimgaText.body.copyWith(color: fg, fontWeight: FontWeight.w600, height: 1.25),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

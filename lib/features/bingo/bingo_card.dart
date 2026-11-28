import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/content_gate.dart';
import '../../core/widgets/glimga_pressable.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../core/widgets/skeleton.dart';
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

    Widget tile(BingoItem item, double textWidth) => _BingoTile(
          text: item.text.resolve(language),
          textWidth: textWidth,
          checked: checked.contains(item.id),
          onTap: () => unawaited(toggle(item)),
        );

    final grid = card.isEmpty
        ? MessageView(icon: GlimgaIcons.grid, title: s.bingoEmpty, body: s.bingoEmptyBody)
        : _grid(card, tile);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(s.bingoTitle),
        Text(s.bingoHint, style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft)),
        const SizedBox(height: GlimgaSpace.sm),
        ContentGate(
          loading: const _BingoSkeleton(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (card.isNotEmpty) ...[
                MetaRow(icon: GlimgaIcons.grid, text: s.bingoProgress(done, card.length), color: GlimgaColors.teal),
                const SizedBox(height: GlimgaSpace.md),
              ],
              grid,
            ],
          ),
        ),
      ],
    );
  }

  Widget _grid(List<BingoItem> card, Widget Function(BingoItem item, double textWidth) tile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Measure once here (LayoutBuilder is not allowed inside the
        // IntrinsicHeight rows below).
        LayoutBuilder(
          builder: (context, constraints) {
            final tileWidth = (constraints.maxWidth - 2 * GlimgaSpace.sm) / 3;
            final textWidth = tileWidth - 2 * (GlimgaSpace.xs + GlimgaSize.controlBorder);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var row = 0; row * 3 < card.length; row++) ...[
                  if (row > 0) const SizedBox(height: GlimgaSpace.sm),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var col = 0; col < 3; col++) ...[
                          if (col > 0) const SizedBox(width: GlimgaSpace.sm),
                          Expanded(
                            child: row * 3 + col < card.length
                                ? tile(card[row * 3 + col], textWidth)
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _BingoSkeleton extends StatelessWidget {
  const _BingoSkeleton();

  @override
  Widget build(BuildContext context) => Skeleton(
        key: const Key('bingo-loading'),
        child: Column(
          children: [
            for (var row = 0; row < 3; row++) ...[
              if (row > 0) const SizedBox(height: GlimgaSpace.sm),
              Row(
                children: [
                  for (var col = 0; col < 3; col++) ...[
                    if (col > 0) const SizedBox(width: GlimgaSpace.sm),
                    const Expanded(child: SkeletonBox(height: 88, radius: GlimgaRadius.md)),
                  ],
                ],
              ),
            ],
          ],
        ),
      );
}

class _BingoTile extends StatelessWidget {
  const _BingoTile({required this.text, required this.textWidth, required this.checked, required this.onTap});

  final String text;
  final double textWidth;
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
          // Narrow side padding: long German words get the room.
          padding: const EdgeInsets.symmetric(horizontal: GlimgaSpace.xs, vertical: GlimgaSpace.sm),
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
                style: _fitLongestWord(
                  context,
                  text,
                  GlimgaText.body.copyWith(color: fg, fontWeight: FontWeight.w600, height: 1.25),
                  textWidth,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Long words (e.g. German compounds) must not break mid-word in narrow
/// tiles: if the longest word does not fit, shrink the text slightly
/// (never below 80 %).
TextStyle _fitLongestWord(BuildContext context, String text, TextStyle style, double maxWidth) {
  if (!maxWidth.isFinite || maxWidth <= 0) return style;
  final scaler = MediaQuery.textScalerOf(context);
  var widest = 0.0;
  for (final word in text.split(RegExp(r'\s+'))) {
    if (word.isEmpty) continue;
    final painter = TextPainter(
      text: TextSpan(text: word, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    if (painter.width > widest) widest = painter.width;
    painter.dispose();
  }
  if (widest <= maxWidth) return style;
  final factor = (maxWidth / widest).clamp(0.8, 1.0);
  return style.copyWith(fontSize: (style.fontSize ?? 16) * factor);
}

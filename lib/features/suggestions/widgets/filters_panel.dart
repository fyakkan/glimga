import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/glimga_pressable.dart';
import '../../../core/widgets/glimga_sheet.dart';
import '../../../core/widgets/glimga_widgets.dart';
import '../../../data/models/common.dart';
import '../../../l10n/app_strings.dart';
import '../../../theme/glimga_icons.dart';
import '../../../theme/glimga_theme.dart';
import '../engine/suggestion_models.dart';
import '../suggestions_controller.dart';

/// Opens the filter sheet (from Today's filter button and the Me menu).
/// Every change re-ranks the deck immediately; "Apply" just closes.
Future<void> showFiltersSheet(BuildContext context) => showGlimgaSheet<void>(
      context,
      size: 0.85,
      builder: (_, controller) => GlimgaSheetBody(controller: controller, child: const FiltersPanel()),
    );

/// Round filter button for the top right of Today, with a small dot when
/// any filter is set.
class FiltersButton extends ConsumerWidget {
  const FiltersButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final active = filtersActive(ref.watch(filtersProvider));
    return GlimgaPressable(
      key: const Key('filters-button'),
      onTap: () => unawaited(showFiltersSheet(context)),
      semanticLabel: active ? '${s.filtersButton}, ${s.filtersOn}' : s.filtersButton,
      child: SizedBox.square(
        dimension: GlimgaSize.button,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: GlimgaSize.button,
              height: GlimgaSize.button,
              decoration: BoxDecoration(
                color: GlimgaColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: GlimgaColors.border, width: GlimgaSize.controlBorder),
              ),
              child: const Icon(GlimgaIcons.filters, size: 26, color: GlimgaColors.ink),
            ),
            if (active)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  key: const Key('filters-badge'),
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: GlimgaColors.glimmer,
                    shape: BoxShape.circle,
                    border: Border.all(color: GlimgaColors.ink, width: GlimgaSize.controlBorder),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Time, company and "Free today" with big chips, plus Reset and Apply.
/// Chips wrap onto new lines, so nothing overflows at large text sizes.
class FiltersPanel extends ConsumerWidget {
  const FiltersPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final filters = ref.watch(filtersProvider);
    final controller = ref.read(filtersProvider.notifier);
    final subLabel = GlimgaText.navTitle;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(header: true, child: Text(s.filtersTitle, style: GlimgaText.title)),
        const SizedBox(height: GlimgaSpace.xl),
        Text(s.timeLabel, style: subLabel),
        const SizedBox(height: GlimgaSpace.md),
        Wrap(
          spacing: GlimgaSpace.sm,
          runSpacing: GlimgaSpace.sm,
          children: [
            for (final t in TimeBudget.values)
              GlimgaChip(
                label: s.timeBudget(t),
                icon: GlimgaIcons.duration,
                selected: filters.time == t,
                onTap: () => controller.setTime(t),
              ),
          ],
        ),
        const SizedBox(height: GlimgaSpace.xl),
        Text(s.companyLabel, style: subLabel),
        const SizedBox(height: GlimgaSpace.md),
        Wrap(
          spacing: GlimgaSpace.sm,
          runSpacing: GlimgaSpace.sm,
          children: [
            for (final c in Company.values)
              GlimgaChip(
                label: s.company(c),
                icon: GlimgaIcons.company(c),
                selected: filters.company == c,
                onTap: () => controller.toggleCompany(c),
              ),
          ],
        ),
        const SizedBox(height: GlimgaSpace.lg),
        GlimgaSwitchRow(
          icon: GlimgaIcons.money,
          title: s.freeToday,
          subtitle: s.freeTodayHint,
          value: filters.freeOnly,
          onChanged: (v) => controller.setFreeOnly(freeOnly: v),
        ),
        const SizedBox(height: GlimgaSpace.xl),
        Row(
          children: [
            Expanded(
              child: GlimgaButton(
                key: const Key('filters-reset'),
                label: s.reset,
                kind: GlimgaButtonKind.secondary,
                onPressed: controller.reset,
              ),
            ),
            const SizedBox(width: GlimgaSpace.md),
            Expanded(
              child: GlimgaButton(
                key: const Key('filters-apply'),
                label: s.apply,
                pill: false,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

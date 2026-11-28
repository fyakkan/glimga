import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/glimga_widgets.dart';
import '../../../data/models/common.dart';
import '../../../l10n/app_strings.dart';
import '../../../theme/glimga_icons.dart';
import '../../../theme/glimga_theme.dart';
import '../engine/suggestion_models.dart';
import '../suggestions_controller.dart';

/// Quick filters: time, company and "Free today". Max 3 taps.
/// Chips wrap onto new lines, so nothing overflows at large text sizes.
class FiltersPanel extends ConsumerWidget {
  const FiltersPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final filters = ref.watch(filtersProvider);
    final controller = ref.read(filtersProvider.notifier);
    final subLabel = GlimgaText.meta.copyWith(color: GlimgaColors.inkSoft);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(s.filtersTitle),
        Text(s.timeLabel, style: subLabel),
        const SizedBox(height: GlimgaSpace.sm),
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
        const SizedBox(height: GlimgaSpace.lg),
        Text(s.companyLabel, style: subLabel),
        const SizedBox(height: GlimgaSpace.sm),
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
        const SizedBox(height: GlimgaSpace.md),
        GlimgaSwitchRow(
          icon: GlimgaIcons.money,
          title: s.freeToday,
          subtitle: s.freeTodayHint,
          value: filters.freeOnly,
          onChanged: (v) => controller.setFreeOnly(freeOnly: v),
        ),
      ],
    );
  }
}

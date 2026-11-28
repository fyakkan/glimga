import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/common.dart';
import '../../../l10n/app_strings.dart';
import '../engine/suggestion_models.dart';
import '../suggestions_controller.dart';

/// Quick filters: time, company and "Free today". Max 3 taps.
/// Chips wrap onto new lines, so nothing overflows at large text sizes.
class FiltersPanel extends ConsumerWidget {
  const FiltersPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final filters = ref.watch(filtersProvider);
    final controller = ref.read(filtersProvider.notifier);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.filtersTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 14),
          Text(s.timeLabel, style: theme.textTheme.titleSmall?.copyWith(color: AppColors.inkSoft)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in TimeBudget.values)
                ChoiceChip(
                  label: Text(s.timeBudget(t)),
                  selected: filters.time == t,
                  onSelected: (_) => controller.setTime(t),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(s.companyLabel, style: theme.textTheme.titleSmall?.copyWith(color: AppColors.inkSoft)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in Company.values)
                ChoiceChip(
                  label: Text('${s.companyEmoji(c)} ${s.company(c)}'),
                  selected: filters.company == c,
                  onSelected: (_) => controller.toggleCompany(c),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          MergeSemantics(
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: filters.freeOnly,
              onChanged: (v) => controller.setFreeOnly(freeOnly: v),
              title: Text('💶 ${s.freeToday}', style: theme.textTheme.titleMedium),
              subtitle: Text(s.freeTodayHint, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.inkSoft)),
            ),
          ),
        ],
      ),
    );
  }
}

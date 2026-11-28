import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../l10n/app_strings.dart';
import '../../suggestions/suggestions_controller.dart';

/// Hidden demo switch: long-press the Glimga logo to open.
Future<void> showDemoSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => const DemoSheet(),
  );
}

class DemoSheet extends ConsumerWidget {
  const DemoSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final demo = ref.watch(demoProvider);
    final controller = ref.read(demoProvider.notifier);

    Widget chip<T>(String label, T? value, T? selected, void Function(T?) onSelect) => ChoiceChip(
          label: Text(label),
          selected: value == selected,
          onSelected: (_) => onSelect(value),
        );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('🧪 ${s.demoTitle}', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(s.demoBody, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft)),
                const SizedBox(height: 20),
                Text(s.demoWeather, style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  chip<WeatherPreset>(s.demoLive, null, demo.weather, controller.setWeather),
                  chip(s.demoSun, WeatherPreset.sun, demo.weather, controller.setWeather),
                  chip(s.demoRain, WeatherPreset.rain, demo.weather, controller.setWeather),
                  chip(s.demoSnow, WeatherPreset.snow, demo.weather, controller.setWeather),
                ]),
                const SizedBox(height: 20),
                Text(s.demoDate, style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  chip<DatePreset>(s.demoToday, null, demo.date, controller.setDate),
                  chip(s.demoSummer, DatePreset.summer, demo.date, controller.setDate),
                  chip(s.demoChristmas, DatePreset.christmas, demo.date, controller.setDate),
                ]),
                const SizedBox(height: 20),
                Text(s.demoTime, style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  chip<TimePreset>(s.demoNow, null, demo.time, controller.setTime),
                  chip(s.demoEvening, TimePreset.evening, demo.time, controller.setTime),
                ]),
                const SizedBox(height: 24),
                BigButton(
                  label: s.demoReset,
                  outlined: true,
                  icon: Icons.restart_alt_rounded,
                  onPressed: controller.reset,
                ),
                const SizedBox(height: 12),
                BigButton(label: s.close, onPressed: () => Navigator.of(context).maybePop()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

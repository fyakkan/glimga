import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/glimga_widgets.dart';
import '../../../l10n/app_strings.dart';
import '../../../theme/glimga_icons.dart';
import '../../../theme/glimga_theme.dart';
import '../../../data/models/weather.dart';
import '../../suggestions/suggestions_controller.dart';

/// Hidden demo switch: long-press the Glimga wordmark to open.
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
    final demo = ref.watch(demoProvider);
    final controller = ref.read(demoProvider.notifier);

    Widget chip<T>(String label, IconData icon, T? value, T? selected, void Function(T?) onSelect) => GlimgaChip(
          label: label,
          icon: icon,
          selected: value == selected,
          onTap: () => onSelect(value),
        );

    Widget group(String title, List<Widget> chips) => Padding(
          padding: const EdgeInsets.only(top: GlimgaSpace.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: GlimgaText.navTitle),
              const SizedBox(height: GlimgaSpace.sm),
              Wrap(spacing: GlimgaSpace.sm, runSpacing: GlimgaSpace.sm, children: chips),
            ],
          ),
        );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(GlimgaSpace.xl, 0, GlimgaSpace.xl, GlimgaSpace.xl),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const IconTile(icon: GlimgaIcons.demo, size: 44),
                    const SizedBox(width: GlimgaSpace.md),
                    Expanded(child: Text(s.demoTitle, style: GlimgaText.title)),
                  ],
                ),
                const SizedBox(height: GlimgaSpace.sm),
                Text(s.demoBody, style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft)),
                group(s.demoWeather, [
                  chip<WeatherPreset>(s.demoLive, GlimgaIcons.reset, null, demo.weather, controller.setWeather),
                  chip(s.demoSun, GlimgaIcons.weather(WeatherCondition.clear), WeatherPreset.sun, demo.weather,
                      controller.setWeather),
                  chip(s.demoRain, GlimgaIcons.weather(WeatherCondition.rain), WeatherPreset.rain, demo.weather,
                      controller.setWeather),
                  chip(s.demoSnow, GlimgaIcons.weather(WeatherCondition.snow), WeatherPreset.snow, demo.weather,
                      controller.setWeather),
                ]),
                group(s.demoDate, [
                  chip<DatePreset>(s.demoToday, GlimgaIcons.calendar, null, demo.date, controller.setDate),
                  chip(s.demoSummer, GlimgaIcons.summer, DatePreset.summer, demo.date, controller.setDate),
                  chip(s.demoChristmas, GlimgaIcons.christmas, DatePreset.christmas, demo.date, controller.setDate),
                ]),
                group(s.demoTime, [
                  chip<TimePreset>(s.demoNow, GlimgaIcons.clock, null, demo.time, controller.setTime),
                  chip(s.demoEvening, GlimgaIcons.evening, TimePreset.evening, demo.time, controller.setTime),
                ]),
                const SizedBox(height: GlimgaSpace.xxl),
                GlimgaButton(
                  label: s.demoReset,
                  icon: GlimgaIcons.reset,
                  kind: GlimgaButtonKind.secondary,
                  onPressed: controller.reset,
                ),
                const SizedBox(height: GlimgaSpace.md),
                GlimgaButton(label: s.close, onPressed: () => Navigator.of(context).maybePop()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

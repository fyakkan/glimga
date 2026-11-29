import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/glimga_sheet.dart';
import '../../../core/widgets/glimga_widgets.dart';
import '../../../l10n/app_strings.dart';
import '../../../theme/glimga_icons.dart';
import '../../../theme/glimga_theme.dart';
import '../../../data/models/weather.dart';
import '../../suggestions/suggestions_controller.dart';
import '../../mission/mission_state.dart';
import '../../smile_unlock/surprise_state.dart';
import '../../suggestions/swipe_hints.dart';

/// Hidden demo switch: long-press the Glimga wordmark to open.
Future<void> showDemoSheet(BuildContext context) {
  return showGlimgaSheet<void>(context, builder: (_, controller) => DemoSheet(controller: controller));
}

class DemoSheet extends ConsumerWidget {
  const DemoSheet({super.key, required this.controller});

  final ScrollController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final demo = ref.watch(demoProvider);
    final demoCtl = ref.read(demoProvider.notifier);

    Widget chip<T>(String label, IconData icon, T? value, T? selected, void Function(T?) onSelect) =>
        GlimgaChip(label: label, icon: icon, selected: value == selected, onTap: () => onSelect(value));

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

    return GlimgaSheetBody(
      controller: controller,
      maxWidth: 560,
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
            chip<WeatherPreset>(s.demoLive, GlimgaIcons.reset, null, demo.weather, demoCtl.setWeather),
            chip(
              s.demoSun,
              GlimgaIcons.weather(WeatherCondition.clear),
              WeatherPreset.sun,
              demo.weather,
              demoCtl.setWeather,
            ),
            chip(
              s.demoRain,
              GlimgaIcons.weather(WeatherCondition.rain),
              WeatherPreset.rain,
              demo.weather,
              demoCtl.setWeather,
            ),
            chip(
              s.demoSnow,
              GlimgaIcons.weather(WeatherCondition.snow),
              WeatherPreset.snow,
              demo.weather,
              demoCtl.setWeather,
            ),
          ]),
          group(s.demoDate, [
            chip<DatePreset>(s.demoToday, GlimgaIcons.calendar, null, demo.date, demoCtl.setDate),
            chip(s.demoSummer, GlimgaIcons.summer, DatePreset.summer, demo.date, demoCtl.setDate),
            chip(s.demoChristmas, GlimgaIcons.christmas, DatePreset.christmas, demo.date, demoCtl.setDate),
          ]),
          group(s.demoTime, [
            chip<TimePreset>(s.demoNow, GlimgaIcons.clock, null, demo.time, demoCtl.setTime),
            chip(s.demoEvening, GlimgaIcons.evening, TimePreset.evening, demo.time, demoCtl.setTime),
          ]),
          group(s.demoLocation, [
            chip<LocationPreset>(s.demoRealLocation, GlimgaIcons.location, null, demo.location, demoCtl.setLocation),
            chip(s.demoAtMarienplatz, GlimgaIcons.local, LocationPreset.marienplatz, demo.location, demoCtl.setLocation),
          ]),
          group(s.demoTheme, [
            chip<ThemePreset>(s.demoThemeAuto, GlimgaIcons.calendar, null, demo.theme, demoCtl.setTheme),
            chip(s.demoThemeOn, GlimgaIcons.christmas, ThemePreset.christmasOn, demo.theme, demoCtl.setTheme),
            chip(s.demoThemeOff, GlimgaIcons.close, ThemePreset.christmasOff, demo.theme, demoCtl.setTheme),
          ]),
          group(s.demoSurprise, [
            GlimgaChip(
              label: s.demoForceSmile,
              icon: GlimgaIcons.smile,
              selected: false,
              onTap: () => unawaited(ref.read(surpriseUnlockProvider.notifier).unlock(strength: 1)),
            ),
            GlimgaChip(
              label: s.demoLockSurprise,
              icon: GlimgaIcons.lock,
              selected: false,
              onTap: () => unawaited(ref.read(surpriseUnlockProvider.notifier).lock()),
            ),
          ]),
          group(s.demoMission, [
            GlimgaChip(
              label: s.demoResetMission,
              icon: GlimgaIcons.reset,
              selected: false,
              onTap: () => unawaited(ref.read(missionLogProvider.notifier).resetToday()),
            ),
            GlimgaChip(
              label: s.demoStreakFive,
              icon: GlimgaIcons.streak,
              selected: false,
              onTap: () => unawaited(ref.read(missionLogProvider.notifier).setDemoStreak()),
            ),
          ]),
          const SizedBox(height: GlimgaSpace.xxl),
          GlimgaButton(
            label: s.demoResetHints,
            icon: GlimgaIcons.replay,
            kind: GlimgaButtonKind.secondary,
            onPressed: () => ref.read(swipeHintsProvider.notifier).reset(),
          ),
          const SizedBox(height: GlimgaSpace.md),
          GlimgaButton(
            label: s.demoReset,
            icon: GlimgaIcons.reset,
            kind: GlimgaButtonKind.secondary,
            onPressed: demoCtl.reset,
          ),
          const SizedBox(height: GlimgaSpace.md),
          GlimgaButton(label: s.close, onPressed: () => Navigator.of(context).maybePop()),
        ],
      ),
    );
  }
}

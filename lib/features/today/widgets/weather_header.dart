import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/sun.dart';
import '../../../core/widgets/glimga_widgets.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../data/weather_repository.dart';
import '../../../l10n/app_strings.dart';
import '../../../theme/glimga_icons.dart';
import '../../../theme/glimga_theme.dart';
import '../../suggestions/suggestions_controller.dart';
import '../weather_controller.dart';
import 'demo_sheet.dart';

/// Greeting + weather (kit "Good Morning, Friend" structure: big bold
/// greeting on the page background, no card), then date and sunset.
class WeatherHeader extends ConsumerWidget {
  const WeatherHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final now = ref.watch(effectiveNowProvider);
    final weather = ref.watch(effectiveWeatherProvider);
    final weatherState = ref.watch(weatherProvider);
    final demo = ref.watch(demoProvider);
    final sunset = sunTimesForMunich(now).sunset;

    final date = _safeFormat(DateFormat.MMMMEEEEd(s.localeName), now);
    final sunsetText = _safeFormat(DateFormat.Hm(s.localeName), sunset);

    final source = weatherState.result?.source;
    final String? sourceNote = demo.weather != null
        ? null
        : switch (source) {
            WeatherSource.cached when !weatherState.loading => s.weatherOffline,
            WeatherSource.demo => s.weatherDemo,
            _ => null,
          };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Long-press the greeting for the hidden demo switch.
        // (Hidden on purpose: no button semantics, no press feedback.)
        GestureDetector(
          onLongPress: () => unawaited(showDemoSheet(context)),
          child: Text(s.greeting(now), style: GlimgaText.headline),
        ),
        const SizedBox(height: GlimgaSpace.md),
        Semantics(
          liveRegion: true,
          child: weather == null
              ? Skeleton(
                  key: const Key('weather-loading'),
                  semanticLabel: s.weatherLoading,
                  child: const Row(
                    children: [
                      SkeletonBox(width: 44, height: 44, radius: GlimgaRadius.md),
                      SizedBox(width: GlimgaSpace.md),
                      SkeletonBox(width: 160, height: 24),
                    ],
                  ),
                )
              : Row(
                  children: [
                    IconTile(
                      icon: GlimgaIcons.weather(weather.condition, isDay: weather.isDay),
                      size: 44,
                      background: GlimgaColors.glimmer,
                    ),
                    const SizedBox(width: GlimgaSpace.md),
                    Expanded(
                      child: Text(
                        '${weather.roundedTemp} °C, ${s.weatherWord(weather.condition)}',
                        style: GlimgaText.navTitle,
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: GlimgaSpace.md),
        Wrap(
          spacing: GlimgaSpace.lg,
          runSpacing: GlimgaSpace.xs,
          children: [
            MetaRow(icon: GlimgaIcons.calendar, text: date),
            MetaRow(icon: GlimgaIcons.sunset, text: s.sunsetAt(sunsetText)),
          ],
        ),
        if (sourceNote != null) ...[
          const SizedBox(height: GlimgaSpace.sm),
          MetaRow(icon: GlimgaIcons.info, text: sourceNote),
        ],
        if (demo.isActive) ...[
          const SizedBox(height: GlimgaSpace.md),
          GlimgaButton(
            label: s.demoActive,
            icon: GlimgaIcons.demo,
            kind: GlimgaButtonKind.secondary,
            onPressed: () => ref.read(demoProvider.notifier).reset(),
          ),
        ],
      ],
    );
  }

  static String _safeFormat(DateFormat format, DateTime value) {
    try {
      return format.format(value);
    } on Object {
      return '${value.day}.${value.month}.';
    }
  }
}

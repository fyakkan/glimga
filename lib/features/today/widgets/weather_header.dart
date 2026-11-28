import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/sun.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/weather_repository.dart';
import '../../../l10n/app_strings.dart';
import '../../suggestions/suggestions_controller.dart';
import '../weather_controller.dart';

/// "Servus! ☀️ 4 °C, dry" plus date and sunset.
class WeatherHeader extends ConsumerWidget {
  const WeatherHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final now = ref.watch(effectiveNowProvider);
    final weather = ref.watch(effectiveWeatherProvider);
    final weatherState = ref.watch(weatherProvider);
    final demo = ref.watch(demoProvider);
    final sunset = sunTimesForMunich(now).sunset;

    final date = _safeFormat(DateFormat.MMMMEEEEd(s.localeName), now);
    final sunsetText = _safeFormat(DateFormat.Hm(s.localeName), sunset);

    final String weatherLine;
    if (weather == null) {
      weatherLine = s.weatherLoading;
    } else {
      weatherLine = '${s.weatherEmoji(weather.condition, isDay: weather.isDay)} '
          '${weather.roundedTemp} °C, ${s.weatherWord(weather.condition)}';
    }

    final source = weatherState.result?.source;
    final String? sourceNote = demo.weather != null
        ? null
        : switch (source) {
            WeatherSource.cached when !weatherState.loading => s.weatherOffline,
            WeatherSource.demo => s.weatherDemo,
            _ => null,
          };

    return AppCard(
      color: AppColors.butter,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.greeting(now), style: theme.textTheme.headlineMedium),
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(weatherLine, style: theme.textTheme.titleLarge),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              InfoPill(label: '📅 $date'),
              InfoPill(label: '🌇 ${s.sunsetAt(sunsetText)}'),
            ],
          ),
          if (sourceNote != null) ...[
            const SizedBox(height: 8),
            Text('ⓘ $sourceNote', style: theme.textTheme.bodySmall?.copyWith(color: AppColors.inkSoft)),
          ],
          if (demo.isActive) ...[
            const SizedBox(height: 12),
            ActionChip(
              avatar: const Icon(Icons.science_rounded, size: 22),
              label: Text(s.demoActive),
              onPressed: () => ref.read(demoProvider.notifier).reset(),
            ),
          ],
        ],
      ),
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

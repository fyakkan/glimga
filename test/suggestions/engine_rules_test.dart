import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/data/models/weather.dart';
import 'package:glimga/features/suggestions/engine/suggestion_engine.dart';
import 'package:glimga/features/suggestions/engine/suggestion_models.dart';
import 'package:glimga/features/suggestions/suggestions_controller.dart';

import '../helpers.dart';

void main() {
  const engine = SuggestionEngine();

  final mixed = [
    place('museum', indoor: true, free: false, category: 'museum', duration: 120),
    place('church', indoor: true, category: 'church', duration: 20),
    place('park', category: 'park', duration: 90),
    place('isar', category: 'water', duration: 120, seasons: {Season.summer}),
    place('square', category: 'square', duration: 30, goodAfterDark: true),
  ];

  List<String> ids(List<Suggestion> list) => list.map((s) => s.id).toList();

  group('weather rules', () {
    test('rain -> indoor only, with the rain reason', () {
      final result = engine.suggest(
        places: mixed,
        events: const [],
        context: ctx(winterNoon, weather(WeatherCondition.rain, 6)),
      );
      expect(ids(result), unorderedEquals(['museum', 'church']));
      expect(result.every((s) => s.indoor), isTrue);
      expect(result.first.reasons, contains(WhyReason.rainyIndoor));
    });

    test('drizzle and thunderstorm count as rain', () {
      for (final c in [WeatherCondition.drizzle, WeatherCondition.thunderstorm]) {
        final result = engine.suggest(places: mixed, events: const [], context: ctx(winterNoon, weather(c, 12)));
        expect(result.every((s) => s.indoor), isTrue, reason: c.name);
      }
    });

    test('snow -> indoor only, with the snow reason', () {
      final result = engine.suggest(
        places: mixed,
        events: [market('xmas')],
        context: ctx(winterNoon, weather(WeatherCondition.snow, -2)),
      );
      expect(result.every((s) => s.indoor), isTrue);
      expect(result.first.reasons, contains(WhyReason.snowyIndoor));
    });

    test('cold + dry in Christmas season -> Christmas market comes first', () {
      final result = engine.suggest(
        places: mixed,
        events: [market('xmas')],
        context: ctx(winterNoon, weather(WeatherCondition.cloudy, 3)),
      );
      expect(result.first.id, 'xmas');
      expect(result.first.mainReason, WhyReason.coldDryMarket);
    });

    test('Christmas market is gone after the season ends', () {
      final result = engine.suggest(
        places: mixed,
        events: [market('xmas')],
        context: ctx(DateTime(2027, 1, 10, 13), weather(WeatherCondition.cloudy, 3)),
      );
      expect(ids(result), isNot(contains('xmas')));
    });

    test('sunny + warm summer -> outdoor first, water gets a cool-off bonus', () {
      final result = engine.suggest(
        places: mixed,
        events: const [],
        context: ctx(summerAfternoon, weather(WeatherCondition.clear, 28)),
      );
      expect(result.first.indoor, isFalse);
      expect(result.first.id, 'isar');
      expect(result.first.reasons, contains(WhyReason.coolOff));
      expect(result.first.reasons, contains(WhyReason.sunnyOutdoor));
    });

    test('cold + dry outside the market season -> cosy indoor beats the park', () {
      final result = engine.suggest(
        places: [
          place('museum', indoor: true, category: 'museum', duration: 120),
          place('park', duration: 120),
        ],
        events: const [],
        context: ctx(DateTime(2026, 2, 10, 12), weather(WeatherCondition.cloudy, 1)),
      );
      expect(result.first.id, 'museum');
      expect(result.first.reasons, contains(WhyReason.cosyIndoor));
    });
  });

  group('season and time of day', () {
    test('summer-only places are hidden in winter', () {
      final result = engine.suggest(
        places: mixed,
        events: const [],
        context: ctx(winterNoon, weather(WeatherCondition.clear, 5)),
      );
      expect(ids(result), isNot(contains('isar')));
    });

    test('after dark: outdoor only if good after dark', () {
      final evening = DateTime(2026, 11, 28, 18, 30);
      final result = engine.suggest(
        places: mixed,
        events: [market('xmas')],
        context: ctx(evening, weather(WeatherCondition.clear, 2)),
      );
      expect(ids(result), containsAll(['square', 'xmas']));
      expect(ids(result), isNot(contains('park')));
      final xmas = result.firstWhere((s) => s.id == 'xmas');
      expect(xmas.reasons, contains(WhyReason.lightsAfterDark));
    });

    test('getting dark: long outdoor walks drop, short ones still fit', () {
      final dusk = DateTime(2026, 11, 28, 15, 45); // sunset ~16:24
      final result = engine.suggest(
        places: [place('short', duration: 20), place('long', duration: 120)],
        events: const [],
        context: ctx(dusk, weather(WeatherCondition.cloudy, 9)),
      );
      expect(ids(result), ['short', 'long']);
      expect(result.first.reasons, contains(WhyReason.beforeDark));
    });

    test('closed weekday and closing time are respected', () {
      final monday = DateTime(2026, 11, 30, 12);
      final hours = OpeningHours(
        opensAt: ClockTime.tryParse('10:00'),
        closesAt: ClockTime.tryParse('18:00'),
        closedWeekdays: const {DateTime.monday},
      );
      final museum = place('museum', indoor: true, hours: hours);
      final ctxRain = weather(WeatherCondition.rain, 8);
      expect(engine.suggest(places: [museum], events: const [], context: ctx(monday, ctxRain)), isEmpty);
      final tuesdayLate = DateTime(2026, 12, 1, 17, 40);
      expect(engine.suggest(places: [museum], events: const [], context: ctx(tuesdayLate, ctxRain)), isEmpty);
      final tuesdayEarly = DateTime(2026, 12, 1, 8);
      final early = engine.suggest(places: [museum], events: const [], context: ctx(tuesdayEarly, ctxRain));
      expect(early.single.opensAt, const ClockTime(10, 0));
    });

    test('event after closing time is not suggested', () {
      final late = DateTime(2026, 11, 28, 21, 30);
      final result = engine.suggest(
        places: const [],
        events: [market('xmas')],
        context: ctx(late, weather(WeatherCondition.clear, 1)),
      );
      expect(result, isEmpty);
    });
  });

  group('stability', () {
    test('same input gives the same order', () {
      final c = ctx(winterNoon, weather(WeatherCondition.cloudy, 9));
      final a = engine.suggest(places: mixed, events: const [], context: c);
      final b = engine.suggest(places: mixed, events: const [], context: c);
      expect(ids(a), ids(b));
    });

    test('every suggestion has at least one reason', () {
      final result = engine.suggest(
        places: mixed,
        events: [market('xmas')],
        context: ctx(winterNoon, weather(WeatherCondition.unknown, 10)),
      );
      expect(result, isNotEmpty);
      expect(result.every((s) => s.reasons.isNotEmpty), isTrue);
    });
  });

  group('demo presets', () {
    test('Christmas date + sun preset gives a cold, dry day', () {
      final date = applyDemoTime(DateTime(2026, 4, 2, 13, 5), const DemoState(date: DatePreset.christmas));
      expect(date.month, 12);
      expect(date.hour, 13);
      final w = demoWeather(WeatherPreset.sun, date);
      expect(w.condition.isDry, isTrue);
      expect(w.isCold, isTrue);
    });

    test('summer + sun preset is warm', () {
      final date = applyDemoTime(DateTime(2026, 11, 28, 12), const DemoState(date: DatePreset.summer));
      expect(date.month, 7);
      expect(demoWeather(WeatherPreset.sun, date).isWarm, isTrue);
    });

    test('evening preset lands shortly before sunset', () {
      final date = applyDemoTime(DateTime(2026, 11, 28, 10), const DemoState(time: TimePreset.evening));
      expect(date.hour, 15);
    });
  });
}

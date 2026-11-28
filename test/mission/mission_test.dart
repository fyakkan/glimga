import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/app_prefs.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/data/models/content_items.dart';
import 'package:glimga/data/models/weather.dart';
import 'package:glimga/features/mission/mission_card.dart';
import 'package:glimga/features/mission/mission_state.dart';
import 'package:glimga/features/suggestions/glimmer_log.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_harness.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final missions = realContent().missions;
  const rain = Weather(condition: WeatherCondition.rain, temperatureC: 9);
  const sun = Weather(condition: WeatherCondition.clear, temperatureC: 20);

  group('pickMission', () {
    test('deterministic per date, independent of the time of day', () {
      final a = pickMission(missions, DateTime(2026, 11, 28, 7));
      final b = pickMission(missions, DateTime(2026, 11, 28, 23, 59));
      expect(a?.id, isNotNull);
      expect(a?.id, b?.id);
    });

    test('changes across days (not the same mission all month)', () {
      final ids = {for (var d = 1; d <= 30; d++) pickMission(missions, DateTime(2026, 11, d))?.id};
      expect(ids.length, greaterThan(5));
    });

    test('rain never picks an outdoor mission; sun may', () {
      expect(missions.where((m) => m.outdoor), isNotEmpty);
      for (var d = 1; d <= 60; d++) {
        final m = pickMission(missions, DateTime(2026, 10, d), weather: rain);
        expect(m?.outdoor, isFalse, reason: '${m?.id}');
      }
      final sunny = {for (var d = 1; d <= 60; d++) pickMission(missions, DateTime(2026, 10, d), weather: sun)?.outdoor};
      expect(sunny, contains(true));
    });

    test('season filter and safe fallbacks', () {
      const summerOnly = Mission(id: 's', text: LocalizedText.same('s'), seasons: {Season.summer});
      const any = Mission(id: 'a', text: LocalizedText.same('a'));
      expect(pickMission([summerOnly, any], DateTime(2026, 12, 1))?.id, 'a');
      // Only out-of-season items left: still shows something.
      expect(pickMission([summerOnly], DateTime(2026, 12, 1))?.id, 's');
      // Only outdoor items and rain: still shows something.
      const out = Mission(id: 'o', text: LocalizedText.same('o'), outdoor: true);
      expect(pickMission([out], DateTime(2026, 12, 1), weather: rain)?.id, 'o');
      expect(pickMission(const [], DateTime(2026, 12, 1)), isNull);
    });
  });

  group('streak', () {
    final today = DateTime(2026, 11, 28, 15);
    String k(int daysAgo) => dateKey(DateTime(2026, 11, 28 - daysAgo));

    test('counts consecutive days ending today', () {
      expect(computeStreak({k(0), k(1), k(2)}, today), 3);
    });

    test('today still open: streak from yesterday is kept', () {
      expect(computeStreak({k(1), k(2)}, today), 2);
    });

    test('a missed day resets the streak', () {
      expect(computeStreak({k(0), k(2), k(3)}, today), 1);
      expect(computeStreak({k(2), k(3)}, today), 0);
      expect(computeStreak(const {}, today), 0);
    });

    test('works across a month boundary', () {
      final dec1 = DateTime(2026, 12, 1);
      expect(computeStreak({'2026-12-01', '2026-11-30', '2026-11-29'}, dec1), 3);
    });

    test('MissionLog parse skips broken entries', () {
      final log = MissionLog.parse(['2026-11-28=servus-driver', 'garbage', '=x', '2026-11-27=']);
      expect(log.done, {'2026-11-28': 'servus-driver', '2026-11-27': ''});
      expect(MissionLog.parse(null).done, isEmpty);
    });

    test('countMissionsThisWeek counts from Monday', () {
      final sat = DateTime(2026, 11, 28);
      expect(countMissionsThisWeek({'2026-11-22', '2026-11-23', '2026-11-28', '2026-11-29'}, sat), 2);
    });
  });

  group('card', () {
    testWidgets('Done stores the state per date, counts toward glimmers, streak increments', (tester) async {
      final prefs = AppPrefs.inMemory();
      // Yesterday and the day before were done.
      await prefs.setStringList(PrefKeys.missionDone, ['2026-11-27=a', '2026-11-26=b']);
      final container = await pumpGlimga(tester, size: const Size(390, 844), prefs: prefs);

      final button = find.byKey(const Key('mission-done-button'));
      await tester.scrollUntilVisible(button, 200, scrollable: find.byType(Scrollable).first);
      // Clear the bottom bar.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(find.text('2-day streak'), findsOneWidget);
      expect(container.read(glimmersThisWeekProvider), 2);

      await tester.tap(button);
      // Confetti keeps animating, so pump a fixed time instead of settling.
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      expect(find.byKey(const Key('mission-done')), findsOneWidget);
      expect(find.text('3-day streak'), findsOneWidget);
      expect(container.read(glimmersThisWeekProvider), 3);

      final stored = prefs.getStringList(PrefKeys.missionDone) ?? const <String>[];
      final todayId = container.read(missionTodayProvider)?.mission.id;
      expect(stored, contains('2026-11-28=$todayId'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a missed day shows a calm fresh-start line', (tester) async {
      final prefs = AppPrefs.inMemory();
      await prefs.setStringList(PrefKeys.missionDone, ['2026-11-25=a']);
      await pumpGlimga(tester, size: const Size(390, 844), prefs: prefs);
      expect(find.byType(MissionCard), findsOneWidget);
      expect(find.text('Any day is a good day to start.'), findsOneWidget);
    });

    testWidgets('demo: set streak to 5, reset mission', (tester) async {
      final container = await pumpGlimga(tester, size: const Size(390, 844));
      final ctl = container.read(missionLogProvider.notifier);
      await ctl.setDemoStreak();
      expect(container.read(missionTodayProvider)?.streak, 5);
      expect(container.read(missionTodayProvider)?.done, isFalse);
      final id = container.read(missionTodayProvider)?.mission.id ?? '';
      await ctl.markDone(id);
      expect(container.read(missionTodayProvider)?.streak, 6);
      await ctl.resetToday();
      expect(container.read(missionTodayProvider)?.done, isFalse);
      expect(container.read(missionTodayProvider)?.streak, 5);
    });

    testWidgets('German at 1.3x on a small phone: no overflow', (tester) async {
      await pumpGlimga(tester, size: const Size(360, 740), textScale: 1.3, language: AppLanguage.de);
      final button = find.byKey(const Key('mission-done-button'));
      await tester.scrollUntilVisible(button, 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('Erledigt'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

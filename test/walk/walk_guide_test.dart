import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/app_prefs.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/data/providers.dart';
import 'package:glimga/features/glimmer_walk/walk_progress.dart';
import 'package:glimga/features/glimmer_walk/walk_state.dart';
import 'package:glimga/features/suggestions/glimmer_log.dart';
import 'package:latlong2/latlong.dart';

import '../app_harness.dart';

void main() {

  group('Google Maps walking route URL', () {
    const a = LatLng(48.13512, 11.56972);
    const b = LatLng(48.13510, 11.57621);
    const c = LatLng(48.13718, 11.57539);

    test('all stops in order: last = destination, others = %7C-separated waypoints', () {
      final uri = googleMapsWalkingRoute(const [a, b, c]);
      expect(
        uri.toString(),
        'https://www.google.com/maps/dir/?api=1&travelmode=walking'
        '&destination=48.13718,11.57539&waypoints=48.13512,11.56972%7C48.13510,11.57621',
      );
      expect(uri.queryParameters['api'], '1');
      expect(uri.queryParameters['travelmode'], 'walking');
      expect(uri.queryParameters['waypoints'], '48.13512,11.56972|48.13510,11.57621');
      expect(uri.toString(), isNot(contains('|')));
      // No origin: Maps starts from the user's current location.
      expect(uri.queryParameters.containsKey('origin'), isFalse);
    });

    test('two stops: one waypoint; one stop: only a destination', () {
      expect(googleMapsWalkingRoute(const [a, c]).queryParameters['waypoints'], '48.13512,11.56972');
      final single = googleMapsWalkingRoute(const [c]);
      expect(single.queryParameters['destination'], '48.13718,11.57539');
      expect(single.queryParameters.containsKey('waypoints'), isFalse);
    });

    test('stop names: "<name>, München" instead of coordinates; empty name keeps coordinates', () {
      final uri = googleMapsWalkingRoute(const [a, b, c], names: const ['Asamkirche', '', "Müller'sches Volksbad"]);
      expect(uri.queryParameters['destination'], "Müller'sches Volksbad, München");
      expect(uri.queryParameters['waypoints'], 'Asamkirche, München|48.13510,11.57621');
      // Still a single valid URL: separator and spaces are encoded.
      expect(uri.toString(), isNot(contains('|')));
      expect(uri.toString(), isNot(contains(' ')));
      expect(uri.toString(), contains('%7C'));
      expect(googleMapsWalkingTo(b, name: 'Fischbrunnen').queryParameters['destination'], 'Fischbrunnen, München');
      expect(googleMapsWalkingTo(b, name: '').queryParameters['destination'], '48.13510,11.57621');
    });

    test('every shipped walk and route builds a URL with all of its stops, by name where checked', () {
      final content = realContent();
      for (final w in [...resolveWalks(content), ...resolveWalks(content, routes: true)]) {
        final uri = googleMapsWalkingRoute(
          [for (final st in w.stops) st.point],
          names: [for (final st in w.stops) st.stop.mapsName],
        );
        final targets = [
          ...(uri.queryParameters['waypoints'] ?? '').split('|'),
          uri.queryParameters['destination'] ?? '',
        ];
        expect(targets.length, w.stops.length, reason: w.walk.id);
        for (var i = 0; i < w.stops.length; i++) {
          final st = w.stops[i];
          final p = st.point;
          final expected = st.stop.mapsName.isEmpty
              ? '${p.latitude.toStringAsFixed(5)},${p.longitude.toStringAsFixed(5)}'
              : '${st.stop.mapsName}, München';
          expect(targets[i], expected, reason: '${w.walk.id} stop ${i + 1}');
        }
        expect(uri.host, 'www.google.com');
      }
    });

    test('shipped stops: ambiguous names (Olympiaberg, Theatron, tea house, garden court) use coordinates', () {
      final content = realContent();
      final stops = [
        for (final w in [...resolveWalks(content), ...resolveWalks(content, routes: true)]) ...w.stops,
      ];
      final byCoords = stops.where((s) => s.stop.mapsName.isEmpty).map((s) => s.stop.name.de).toSet();
      expect(byCoords, {'Olympiaberg (Aussicht)', 'Theatron am Olympiasee', 'Japanisches Teehaus', 'Kabinettsgarten der Residenz'});
    });

    test('directions to one stop: walking, destination only, no origin', () {
      final uri = googleMapsWalkingTo(b);
      expect(uri.toString(), 'https://www.google.com/maps/dir/?api=1&travelmode=walking&destination=48.13510,11.57621');
      expect(uri.queryParameters.containsKey('origin'), isFalse);
    });
  });

  group('walk progress', () {
    ProviderContainer container(AppPrefs prefs, DateTime now) {
      final c = ProviderContainer(
        overrides: [
          appPrefsProvider.overrideWithValue(prefs),
          clockProvider.overrideWithValue(() => now),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    final saturday = DateTime(2026, 11, 28, 15);

    test('next advances; finishing returns true once the last stop is reached', () async {
      final c = container(AppPrefs.inMemory(), saturday);
      final ctrl = c.read(walkProgressProvider.notifier);
      expect(c.read(walkProgressProvider).stepOf('walk-x'), 0);
      expect(await ctrl.advance('walk-x', 3), isFalse);
      expect(c.read(walkProgressProvider).stepOf('walk-x'), 1);
      expect(await ctrl.advance('walk-x', 3), isFalse);
      expect(await ctrl.advance('walk-x', 3), isTrue);
      expect(c.read(walkProgressProvider).stepOf('walk-x'), 3);
      // Already finished: nothing more happens.
      expect(await ctrl.advance('walk-x', 3), isFalse);
      expect(c.read(walkProgressProvider).stepOf('walk-x'), 3);
    });

    test('progress is saved per date: survives a restart, a new day starts fresh', () async {
      final prefs = AppPrefs.inMemory();
      final first = container(prefs, saturday);
      await first.read(walkProgressProvider.notifier).advance('walk-x', 3);
      expect(prefs.getStringList('${PrefKeys.walkProgressPrefix}2026-11-28'), ['walk-x=1']);

      final later = container(prefs, DateTime(2026, 11, 28, 20));
      expect(later.read(walkProgressProvider).stepOf('walk-x'), 1);

      final sunday = container(prefs, DateTime(2026, 11, 29, 9));
      expect(sunday.read(walkProgressProvider).stepOf('walk-x'), 0);
    });

    test('a finished walk counts as one glimmer this week (not twice the same day)', () async {
      final c = container(AppPrefs.inMemory(), saturday);
      final ctrl = c.read(walkProgressProvider.notifier);
      expect(c.read(glimmersThisWeekProvider), 0);
      for (var i = 0; i < 3; i++) {
        await ctrl.advance('walk-x', 3);
      }
      expect(c.read(walkProgressProvider).finishedToday('walk-x'), isTrue);
      expect(c.read(glimmersThisWeekProvider), 1);
      // Restart and walk it again: still one glimmer for this walk today.
      await ctrl.restart('walk-x');
      for (var i = 0; i < 3; i++) {
        await ctrl.advance('walk-x', 3);
      }
      expect(c.read(glimmersThisWeekProvider), 1);
      // A different walk is another glimmer.
      for (var i = 0; i < 4; i++) {
        await ctrl.advance('route-y', 4);
      }
      expect(c.read(glimmersThisWeekProvider), 2);
    });

    test('restart goes back to stop 1 and keeps the finished record', () async {
      final c = container(AppPrefs.inMemory(), saturday);
      final ctrl = c.read(walkProgressProvider.notifier);
      await ctrl.advance('walk-x', 2);
      await ctrl.advance('walk-x', 2);
      await ctrl.restart('walk-x');
      expect(c.read(walkProgressProvider).stepOf('walk-x'), 0);
      expect(c.read(walkProgressProvider).finishedToday('walk-x'), isTrue);
    });

    test('countWalksThisWeek: Monday to today only, broken entries ignored', () {
      final done = {'2026-11-23=a', '2026-11-28=b', '2026-11-22=c', 'garbage', '2026-11-29=d'};
      expect(countWalksThisWeek(done, saturday), 2);
    });

    test('broken stored steps are skipped, never thrown', () {
      expect(WalkProgress.parseSteps(['a=1', 'b=x', '=2', 'c=-1', 'd']), {'a': 1});
      expect(WalkProgress.parseSteps(null), isEmpty);
    });
  });

  group('step guide on the page', () {
    Future<ProviderContainer> openSurprise(
      WidgetTester tester, {
      Size size = const Size(390, 844),
      double textScale = 1.0,
      AppLanguage language = AppLanguage.en,
    }) async {
      final c = await pumpGlimga(
        tester,
        size: size,
        textScale: textScale,
        language: language,
        overrides: [walkTileProviderProvider.overrideWithValue(_BlankTiles())],
      );
      await tester.tap(find.text(language == AppLanguage.de ? 'Bummel' : 'Walk'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('walk-surprise-me')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      return c;
    }

    Future<void> tapKey(WidgetTester tester, Key key) async {
      await tester.scrollUntilVisible(find.byKey(key), 150, scrollable: find.byType(Scrollable).last);
      await tester.pump();
      await tester.tap(find.byKey(key));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('start button, then stop by stop to "Walk complete", which counts on Me', (tester) async {
      final c = await openSurprise(tester);
      final walk = c.read(walkOfTheDayProvider).value;
      expect(walk, isNotNull);
      final stops = walk?.stops ?? const [];
      expect(find.byKey(const Key('walk-start-google-maps')), findsOneWidget);
      expect(find.text('Start walk in Google Maps'), findsOneWidget);

      await tester.scrollUntilVisible(find.byKey(const Key('walk-guide')), 150, scrollable: find.byType(Scrollable).last);
      expect(find.text('Stop 1 of 3'), findsOneWidget);
      expect(find.text('Directions to this stop'), findsOneWidget);
      // Stop 1 is the current one; nothing to restart yet.
      expect(find.byKey(const Key('walk-marker-active-1')), findsOneWidget);
      expect(find.byKey(const Key('walk-restart')), findsNothing);

      await tapKey(tester, const Key('walk-guide-next'));
      expect(find.text('Stop 2 of 3'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('walk-guide-name'))).data,
        stops[1].stop.name.en,
      );
      expect(find.byKey(const Key('walk-marker-active-2')), findsOneWidget);
      expect(find.byKey(const Key('walk-marker-2')), findsNothing);
      expect(find.byKey(const Key('walk-restart')), findsOneWidget);

      await tapKey(tester, const Key('walk-guide-next'));
      expect(find.text("I'm here – finish"), findsOneWidget);
      await tapKey(tester, const Key('walk-guide-next'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.byKey(const Key('walk-guide-complete')), findsOneWidget);
      expect(find.text('Walk complete!'), findsOneWidget);
      expect(c.read(glimmersThisWeekProvider), 1);
      expect(tester.takeException(), isNull);

      // Restart: back to stop 1, the glimmer stays.
      await tapKey(tester, const Key('walk-restart'));
      expect(find.text('Stop 1 of 3'), findsOneWidget);
      expect(c.read(glimmersThisWeekProvider), 1);
    });

    testWidgets('leaving the walk keeps the progress', (tester) async {
      await openSurprise(tester);
      await tapKey(tester, const Key('walk-guide-next'));
      expect(find.text('Stop 2 of 3'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Walk'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('walk-surprise-me')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.scrollUntilVisible(find.byKey(const Key('walk-guide')), 150, scrollable: find.byType(Scrollable).last);
      expect(find.text('Stop 2 of 3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('mode A route has the start button and the guide too', (tester) async {
      await pumpGlimga(tester, size: const Size(390, 844), overrides: [
        walkTileProviderProvider.overrideWithValue(_BlankTiles()),
      ]);
      await tester.tap(find.text('Walk'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('walk-go-somewhere')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('route-to-olympiapark')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('route-to-olympiapark')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byKey(const Key('walk-start-google-maps')), findsOneWidget);
      await tester.scrollUntilVisible(find.byKey(const Key('walk-guide')), 150, scrollable: find.byType(Scrollable).last);
      expect(find.text('Stop 1 of 3'), findsOneWidget);
      // Per-stop "Open in Maps" stays in the list.
      await tester.scrollUntilVisible(find.byKey(const Key('walk-stop-3')), 200, scrollable: find.byType(Scrollable).last);
      expect(find.text('Open in Maps'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('German at 1.3x on a small phone: guide fits, no overflow', (tester) async {
      await openSurprise(tester, size: const Size(360, 740), textScale: 1.3, language: AppLanguage.de);
      expect(find.text('Spaziergang in Google Maps starten'), findsOneWidget);
      await tapKey(tester, const Key('walk-guide-next'));
      expect(find.text('Halt 2 von 3'), findsOneWidget);
      expect(find.text('Bin da – nächster Halt'), findsOneWidget);
      expect(find.text('Weg zu diesem Halt'), findsOneWidget);
      await tapKey(tester, const Key('walk-guide-next'));
      await tapKey(tester, const Key('walk-guide-next'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Spaziergang geschafft!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tablet landscape: guide next to the map, no overflow', (tester) async {
      await openSurprise(tester, size: const Size(1280, 800));
      expect(find.byKey(const Key('walk-guide')), findsOneWidget);
      expect(find.byKey(const Key('walk-start-google-maps')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

/// A 1x1 transparent PNG, so map tests never touch the network.
class _BlankTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) => MemoryImage(transparentPng);
}

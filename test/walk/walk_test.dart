import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/content_repository.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/data/models/content_items.dart';
import 'package:glimga/data/models/weather.dart';
import 'package:glimga/features/glimmer_walk/glimmer_walk_page.dart';
import 'package:glimga/features/glimmer_walk/walk_state.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import '../app_harness.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final content = realContent();
  final walks = resolveWalks(content);
  const rain = Weather(condition: WeatherCondition.rain, temperatureC: 8);
  const sun = Weather(condition: WeatherCondition.clear, temperatureC: 18);

  group('data', () {
    test('all 4 shipped walks resolve, 3 stops each', () {
      expect(content.walks, hasLength(4));
      expect(walks, hasLength(4));
      for (final w in walks) {
        expect(w.stops, hasLength(3), reason: w.walk.id);
      }
    });

    test('every stop uses a places.json place and its exact coordinates, inside Munich', () {
      final places = {for (final p in content.places) p.id: p};
      for (final w in walks) {
        for (final st in w.stops) {
          final place = places[st.stop.placeId];
          expect(place, isNotNull, reason: '${w.walk.id}: ${st.stop.placeId}');
          expect(st.point.latitude, place?.lat);
          expect(st.point.longitude, place?.lon);
          expect(MunichBounds.contains(st.point.latitude, st.point.longitude), isTrue);
          // Walk data never carries its own coordinates.
          expect(st.stop.lat, isNull);
        }
      }
    });

    test('stops are a short walk apart (no stop on the wrong side of town)', () {
      for (final w in walks) {
        for (final st in w.stops.skip(1)) {
          expect(st.walkMinutesFromPrevious, inInclusiveRange(1, 25), reason: '${w.walk.id} ${st.stop.placeId}');
        }
      }
    });

    test('unknown place or a stop outside Munich drops the walk', () {
      GlimmerWalk walk(List<WalkStop> stops) =>
          GlimmerWalk(id: 'w', title: const LocalizedText.same('W'), stops: stops);
      const a = WalkStop(name: LocalizedText.same('A'), lat: 48.137, lon: 11.575);
      const unknown = WalkStop(name: LocalizedText.same('B'), placeId: 'does-not-exist');
      const berlin = WalkStop(name: LocalizedText.same('C'), lat: 52.52, lon: 13.40);
      expect(resolveWalk(walk([a, unknown]), const {}), isNull);
      expect(resolveWalk(walk([a, berlin]), const {}), isNull);
      expect(resolveWalk(walk([a, a]), const {}), isNotNull);
    });

    test('walkingMinutes: ~1 km straight line is about 18 min', () {
      expect(walkingMinutes(1000), 18);
      expect(walkingMinutes(0), 1);
    });
  });

  group('pickWalk', () {
    test('deterministic per date', () {
      final a = pickWalk(walks, DateTime(2026, 11, 28, 8), weather: sun);
      final b = pickWalk(walks, DateTime(2026, 11, 28, 22), weather: sun);
      expect(a?.walk.id, b?.walk.id);
      final ids = {for (var d = 1; d <= 30; d++) pickWalk(walks, DateTime(2026, 6, d), weather: sun)?.walk.id};
      expect(ids.length, greaterThan(1));
    });

    test('rain picks the shortest walk on every date', () {
      final shortest = walks.map((w) => w.walk.durationMinutes).reduce((a, b) => a < b ? a : b);
      for (var d = 1; d <= 30; d++) {
        expect(pickWalk(walks, DateTime(2026, 11, d), weather: rain)?.walk.durationMinutes, shortest);
      }
    });

    test('no walks: null', () {
      expect(pickWalk(const [], DateTime(2026, 11, 28)), isNull);
    });
  });

  group('mode A routes', () {
    final routes = resolveWalks(content, routes: true);

    test('3 destinations, each with 3-5 resolvable stops inside Munich', () {
      expect(content.routes, hasLength(3));
      expect(routes, hasLength(3));
      for (final r in routes) {
        expect(r.stops.length, inInclusiveRange(3, 5), reason: r.walk.id);
        for (final st in r.stops) {
          expect(MunichBounds.contains(st.point.latitude, st.point.longitude), isTrue);
        }
        for (final st in r.stops.skip(1)) {
          expect(st.walkMinutesFromPrevious, inInclusiveRange(1, 25), reason: '${r.walk.id} ${st.stop.name.en}');
        }
      }
    });

    test('stops use places.json coordinates (the only exception is the checked Olympiaturm)', () {
      final places = {for (final p in content.places) p.id: p};
      for (final r in routes) {
        for (final st in r.stops) {
          if (st.stop.placeId.isEmpty) {
            expect(st.stop.name.en, 'Olympic Tower', reason: 'unexpected stop without place_id');
            continue;
          }
          expect(st.point.latitude, places[st.stop.placeId]?.lat);
        }
      }
    });

    testWidgets('pick a destination: route page with map, note and stops; no rain tip', (tester) async {
      await pumpGlimga(tester, size: const Size(390, 844), overrides: [
        walkTileProviderProvider.overrideWithValue(_BlankTiles()),
      ]);
      await tester.tap(find.text('Walk'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('walk-go-somewhere')));
      await tester.pumpAndSettle();
      expect(find.text('Where would you like to go?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('route-to-marienplatz')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('To Marienplatz'), findsOneWidget);
      expect(find.text('Straight lines show direction, not the exact path.'), findsOneWidget);
      expect(find.text("It's wet today – so here is the shortest walk."), findsNothing);
      await tester.scrollUntilVisible(find.byKey(const Key('walk-stop-4')), 200, scrollable: find.byType(Scrollable).last);
      expect(find.text('Open in Maps'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('German at 1.3x on a small phone: picker has no overflow', (tester) async {
      await pumpGlimga(tester, size: const Size(360, 740), textScale: 1.3, language: AppLanguage.de);
      await tester.tap(find.text('Bummel'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('walk-go-somewhere')));
      await tester.pumpAndSettle();
      expect(find.text('Wohin möchtest du?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  test('maps links: geo on Android, Apple Maps on iOS, Google web as fallback', () {
    const p = LatLng(48.1372, 11.5755);
    final android = mapsUris(p, 'Marienplatz', platform: TargetPlatform.android);
    expect(android.first.scheme, 'geo');
    expect(android.first.toString(), startsWith('geo:48.13720,11.57550'));
    final ios = mapsUris(p, 'Marienplatz', platform: TargetPlatform.iOS);
    expect(ios.first.host, 'maps.apple.com');
    expect(ios.last.host, 'www.google.com');
  });

  group('page', () {
    Future<void> openWalk(
      WidgetTester tester, {
      Size size = const Size(390, 844),
      ContentBundle? bundle,
      TileProvider? tiles,
    }) async {
      await pumpGlimga(
        tester,
        size: size,
        content: bundle,
        overrides: [walkTileProviderProvider.overrideWithValue(tiles ?? _BlankTiles())],
      );
      await tester.tap(find.text('Walk'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('walk-surprise-me')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }

    testWidgets('Surprise me opens the walk: map, attribution, note, 3 stops', (tester) async {
      await openWalk(tester);
      expect(find.byType(GlimmerWalkPage), findsOneWidget);
      expect(find.text('Straight lines show direction, not the exact path.'), findsOneWidget);
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
      for (var i = 1; i <= 3; i++) {
        await tester.scrollUntilVisible(find.byKey(Key('walk-stop-$i')), 200, scrollable: find.byType(Scrollable).last);
      }
      expect(find.text('Open in Maps'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tiles fail (no internet): calm error with Try again, stop list still works', (tester) async {
      await openWalk(tester, tiles: _OfflineTiles());
      for (var i = 0; i < 20 && find.byKey(const Key('walk-map-error')).evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byKey(const Key('walk-map-error')), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      await tester.scrollUntilVisible(find.byKey(const Key('walk-stop-3')), 200, scrollable: find.byType(Scrollable).last);
      expect(find.text('Open in Maps'), findsWidgets);
      // Only the simulated broken tiles may have reported an error.
      final error = tester.takeException();
      expect(error == null || '$error'.contains('Codec failed'), isTrue, reason: '$error');
    });

    testWidgets('no resolvable walk: friendly empty state', (tester) async {
      await openWalk(tester, bundle: ContentBundle(places: content.places));
      expect(find.text('No walk available today.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tablet landscape: map and list side by side, no overflow', (tester) async {
      await openWalk(tester, size: const Size(1280, 800));
      expect(find.byType(WalkMap), findsOneWidget);
      expect(find.byKey(const Key('walk-stop-1')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('German at 1.3x on a small phone: no overflow', (tester) async {
      await pumpGlimga(tester, size: const Size(360, 740), textScale: 1.3, language: AppLanguage.de);
      await tester.tap(find.text('Bummel'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('walk-surprise-me')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Gerade Linien zeigen die Richtung, nicht den genauen Weg.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

/// Every tile fails to decode, like a phone without internet.
class _OfflineTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) => MemoryImage(Uint8List(4));
}

/// A 1x1 transparent PNG, so map tests never touch the network.
class _BlankTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) => MemoryImage(transparentPng);
}

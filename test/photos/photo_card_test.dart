import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/app_prefs.dart';
import 'package:glimga/data/fallback_photos.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/data/models/place.dart';
import 'package:glimga/data/models/weather.dart';
import 'package:glimga/features/suggestions/engine/suggestion_engine.dart';
import 'package:glimga/features/suggestions/engine/suggestion_models.dart';
import 'package:glimga/features/suggestions/suggestions_controller.dart';
import 'package:glimga/features/suggestions/widgets/suggestion_card.dart';
import 'package:glimga/l10n/app_strings.dart';
import 'package:glimga/theme/glimga_icons.dart';
import 'package:glimga/theme/glimga_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;

import '../app_harness.dart';

/// WCAG relative luminance of an sRGB colour given as 0..1 channels.
double _luminance(double r, double g, double b) {
  double lin(double c) => c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b);
}

/// Contrast of white text on [r],[g],[b] darkened by a black scrim of
/// [alpha] (Flutter blends in sRGB space).
double _whiteContrastOn(double r, double g, double b, double alpha) {
  final k = 1 - alpha;
  return 1.05 / (_luminance(r * k, g * k, b * k) + 0.05);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final content = realContent();

  group('every card has a photo', () {
    test('fallback photos: 8-10 general Munich views, bundled, attributed, max 1000 px', () {
      expect(fallbackPhotos.length, inInclusiveRange(8, 10));
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('- assets/images/fallback/'));
      expect(pubspec, contains('- assets/images/events/'));
      for (final p in fallbackPhotos.values) {
        expect(File(p.imageAsset).existsSync(), isTrue, reason: p.imageAsset);
        expect(p.author, isNotEmpty);
        expect(p.licence, isNot(contains('NC')));
        expect(p.sourceUrl, startsWith('https://commons.wikimedia.org/wiki/File:'));
        final image = img.decodeJpg(File(p.imageAsset).readAsBytesSync());
        expect(image, isNotNull, reason: p.imageAsset);
        expect(math.max(image?.width ?? 0, image?.height ?? 0), lessThanOrEqualTo(1000), reason: p.imageAsset);
      }
      // The specific landmarks used before are gone (could be mistaken for a card's place).
      for (final old in ['monopteros', 'olympiapark', 'marienplatz']) {
        expect(fallbackPhotos.keys.where((k) => k.contains(old)), isEmpty);
      }
    });

    test('fallback is deterministic per card id', () {
      expect(fallbackIndexFor('some-id'), fallbackIndexFor('some-id'));
      final picked = {for (var i = 0; i < 40; i++) fallbackIndexFor('card-$i')};
      expect(picked.length, greaterThan(4), reason: 'ids spread over the views');
    });

    test('never the same fallback on two consecutive cards', () {
      // Worst case: every card prefers the same view.
      final sameIndex = <String>[];
      for (var i = 0; sameIndex.length < 6; i++) {
        if (fallbackIndexFor('x$i') == fallbackIndexFor('x0')) sameIndex.add('x$i');
      }
      final out = assignFallbackPhotos<(String, PlacePhoto)>(
        [for (final id in sameIndex) (id, PlacePhoto.none)],
        photoOf: (t) => t.$2,
        idOf: (t) => t.$1,
        withPhoto: (t, p) => (t.$1, p),
      );
      for (var i = 1; i < out.length; i++) {
        expect(out[i].$2.imageAsset, isNot(out[i - 1].$2.imageAsset), reason: 'cards ${i - 1} and $i');
      }
      // And in the real deck, every day of the season, with every filter.
      for (var d = 0; d < 40; d++) {
        for (final time in TimeBudget.values) {
          final deck = const SuggestionEngine().suggest(
            places: content.places,
            events: content.events,
            context: SuggestionContext(
              now: DateTime(2026, 11, 20, 14).add(Duration(days: d)),
              weather: const Weather(condition: WeatherCondition.cloudy, temperatureC: 3),
              filters: SuggestionFilters(time: time),
            ),
          );
          for (var i = 1; i < deck.length; i++) {
            expect(deck[i].photo.isEmpty, isFalse);
            expect(deck[i].photo.imageAsset, isNot(deck[i - 1].photo.imageAsset), reason: 'day $d, ${deck[i].id}');
          }
        }
      }
    });

    test('shipped events: stored photos exist with full attribution', () {
      final withPhoto = content.events.where((e) => !e.photo.isEmpty).toList();
      expect(withPhoto, isNotEmpty);
      for (final e in withPhoto) {
        expect(File(e.photo.imageAsset).existsSync(), isTrue, reason: e.id);
        expect(e.photo.author, isNotEmpty, reason: e.id);
        expect(e.photo.sourceUrl, startsWith('https://commons.wikimedia.org/'), reason: e.id);
      }
    });

    test('added photos (events + fallbacks) stay under ~4 MB, each a JPEG <= 1000 px wide', () {
      var total = 0;
      for (final dir in ['assets/images/events', 'assets/images/fallback']) {
        for (final f in Directory(dir).listSync().whereType<File>()) {
          final bytes = f.readAsBytesSync();
          expect(bytes.take(2), [0xFF, 0xD8], reason: f.path);
          final decoded = img.decodeJpg(bytes);
          expect(decoded, isNotNull, reason: f.path);
          expect(decoded?.width ?? 0, lessThanOrEqualTo(1000), reason: f.path);
          total += bytes.length;
        }
      }
      expect(total, lessThan(4 * 1024 * 1024));
    });

    test('engine: every suggestion on every kind of day has a photo', () {
      const engine = SuggestionEngine();
      for (final when in [DateTime(2026, 11, 28, 13), DateTime(2026, 7, 20, 11), DateTime(2026, 12, 5, 17)]) {
        for (final c in WeatherCondition.values) {
          final ctx = SuggestionContext(
            now: when,
            weather: Weather(condition: c, temperatureC: 10),
            filters: const SuggestionFilters(time: TimeBudget.day),
          );
          final list = engine.suggest(places: content.places, events: content.events, context: ctx);
          for (final s in list) {
            expect(s.photo.isEmpty, isFalse, reason: '${s.id} on $when ($c)');
          }
        }
      }
    });
  });

  group('contrast', () {
    test('scrim tokens: white text passes AA even on a pure white pixel', () {
      expect(_whiteContrastOn(1, 1, 1, GlimgaPhoto.scrimUnderText), greaterThanOrEqualTo(4.5));
      expect(_whiteContrastOn(1, 1, 1, GlimgaPhoto.chip), greaterThanOrEqualTo(4.5));
    });

    test('every bundled photo: white text on the scrim reaches 4.5:1 at the text position', () {
      final files = [
        for (final dir in ['assets/images/places', 'assets/images/events', 'assets/images/fallback'])
          ...Directory(dir).listSync().whereType<File>(),
      ];
      var worst = double.infinity;
      var worstFile = '';
      for (final f in files) {
        final image = img.decodeJpg(f.readAsBytesSync());
        if (image == null) fail('${f.path} does not decode');
        // Title/meta sit in the bottom ~45 %, the chip top-left: check the
        // brightest pixel of both areas against the scrim under them.
        double brightest(int y0, int y1, int x1) {
          var maxL = -1.0;
          var contrast = 0.0;
          for (var y = y0; y < y1; y += 2) {
            for (var x = 0; x < x1; x += 2) {
              final p = image.getPixel(x, y);
              final l = _luminance(p.rNormalized.toDouble(), p.gNormalized.toDouble(), p.bNormalized.toDouble());
              if (l > maxL) {
                maxL = l;
                contrast = _whiteContrastOn(
                  p.rNormalized.toDouble(),
                  p.gNormalized.toDouble(),
                  p.bNormalized.toDouble(),
                  y0 == 0 ? GlimgaPhoto.chip : GlimgaPhoto.scrimUnderText,
                );
              }
            }
          }
          return contrast;
        }

        final bottom = brightest((image.height * 0.55).round(), image.height, image.width);
        final top = brightest(0, (image.height * 0.2).round(), (image.width * 0.8).round());
        final c = math.min(bottom, top);
        if (c < worst) {
          worst = c;
          worstFile = f.path;
        }
        expect(c, greaterThanOrEqualTo(4.5), reason: f.path);
      }
      // Printed so the brightest photo is visible in the test log.
      // ignore: avoid_print
      print('Lowest white-text contrast: ${worst.toStringAsFixed(2)}:1 ($worstFile)');
    });
  });

  group('card', () {
    const s = AppStrings(AppLanguage.en);
    Suggestion sug({SuggestionKind kind = SuggestionKind.place, bool verified = true, int? month}) => Suggestion(
          id: 'x',
          kind: kind,
          title: const LocalizedText.same('X'),
          description: const LocalizedText.same(''),
          category: 'park',
          durationMinutes: 30,
          free: true,
          indoor: false,
          reasons: const [WhyReason.freeFun],
          score: 1,
          verified: verified,
          startMonth: month,
        );

    test('time info: unverified event is vague, place without hours is "Anytime"', () {
      expect(cardTimeInfo(s, sug(kind: SuggestionKind.event, verified: false, month: 12)), 'Usually in Advent');
      expect(cardTimeInfo(s, sug()), 'Anytime');
    });

    testWidgets('Today card: photo, title, area and time only (no chip, save or More info)', (tester) async {
      await pumpGlimga(tester, size: const Size(390, 844));
      expect(find.byKey(const Key('card-why-now')), findsNothing);
      expect(find.byIcon(GlimgaIcons.bookmark), findsNothing);
      expect(find.text('More info'), findsNothing);
      expect(find.byKey(const Key('card-title')).hitTestable(), findsOneWidget);
      expect(find.byKey(const Key('card-time')).hitTestable(), findsOneWidget);
      expect(find.byKey(const Key('photo-image')), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Save in the details sheet toggles the saved list', (tester) async {
      final container = await pumpGlimga(tester, size: const Size(390, 844));
      final topId = container.read(suggestionsProvider).value?.suggestions.first.id ?? '';
      await tester.tap(find.byKey(const Key('card-title')).hitTestable().first);
      await tester.pumpAndSettle();
      final button = find.byKey(Key('sheet-save-$topId'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(find.text('Save'), findsOneWidget);
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(container.read(savedProvider), contains(topId));
      expect(find.text('Saved'), findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(container.read(savedProvider), isNot(contains(topId)));
    });

    testWidgets('360 dp phone, German, 1.3x: buttons visible without scrolling, no overflow', (tester) async {
      await pumpGlimga(tester, size: const Size(360, 740), textScale: 1.3, language: AppLanguage.de);
      expect(find.byKey(const Key('card-title')).hitTestable(), findsOneWidget);
      // The timing is never cut off (it moves to its own line if needed).
      final time = tester.widget<Text>(find.byKey(const Key('card-time')).hitTestable());
      expect(time.maxLines, isNull);
      expect(time.overflow, isNot(TextOverflow.ellipsis));
      for (final label in ['Weiter', 'Mach ich!']) {
        final f = find.text(label).hitTestable();
        expect(f, findsOneWidget, reason: label);
        expect(tester.getRect(f).bottom, lessThanOrEqualTo(740), reason: label);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('offline (header grows by the "last known weather" line): buttons still visible', (tester) async {
      final prefs = AppPrefs.inMemory();
      await prefs.setString(
        PrefKeys.weatherCache,
        jsonEncode(const Weather(condition: WeatherCondition.cloudy, temperatureC: -1).toJson()),
      );
      await pumpGlimga(
        tester,
        size: const Size(360, 740),
        textScale: 1.3,
        language: AppLanguage.de,
        prefs: prefs,
        weatherClient: MockClient((_) async => throw const SocketException('offline')),
      );
      expect(find.text('Offline – letztes bekanntes Wetter'), findsOneWidget);
      for (final label in ['Weiter', 'Mach ich!']) {
        expect(find.text(label).hitTestable(), findsOneWidget, reason: label);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('tablet landscape: card has a sensible max width', (tester) async {
      await pumpGlimga(tester, size: const Size(1280, 800));
      final card = find.byType(SuggestionCard).hitTestable().first;
      expect(tester.getSize(card).width, lessThanOrEqualTo(520));
      expect(tester.takeException(), isNull);
    });
  });
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/app.dart';
import 'package:glimga/core/json.dart';
import 'package:glimga/core/widgets/place_photo.dart';
import 'package:glimga/data/app_prefs.dart';
import 'package:glimga/data/content_repository.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/data/models/content_items.dart';
import 'package:glimga/data/models/event.dart';
import 'package:glimga/data/models/place.dart';
import 'package:glimga/data/providers.dart';
import 'package:glimga/features/seasonal/christmas_theme.dart';
import 'package:glimga/data/weather_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Real shipped content, read synchronously so tests are deterministic.
ContentBundle realContent() {
  String read(String f) => File('assets/data/$f').readAsStringSync();
  return ContentBundle(
    places: decodeItems(read('places.json'), Place.fromJson),
    events: decodeItems(read('events.json'), CityEvent.fromJson),
    phrases: decodeItems(read('phrases.json'), Phrase.fromJson),
    bingoItems: decodeItems(read('bingo_items.json'), BingoItem.fromJson),
    missions: decodeItems(read('missions.json'), Mission.fromJson),
    walks: decodeItems(read('walks.json'), GlimmerWalk.fromJson),
    routes: decodeItems(read('routes.json'), GlimmerWalk.fromJson),
    goodNews: decodeItems(read('good_news.json'), GoodNewsItem.fromJson),
    secrets: decodeItems(read('secrets.json'), MunichSecret.fromJson),
  );
}

const _weatherBody = '{"current":{"temperature_2m":3.2,"weather_code":3,"is_day":1}}';

/// Saturday 28 Nov 2026, 13:00: Christmas markets are open.
final DateTime harnessNow = DateTime(2026, 11, 28, 13);

/// Pumps the whole app with deterministic content, weather and time.
Future<ProviderContainer> pumpGlimga(
  WidgetTester tester, {
  required Size size,
  double textScale = 1.0,
  bool onboarded = true,
  AppLanguage language = AppLanguage.en,
  AppPrefs? prefs,
  ContentBundle? content,
  Future<ContentBundle> Function()? loadContent,
  http.Client? weatherClient,
  bool settle = true,
  ImageProvider Function(String url)? photos,
  List<Override> overrides = const [],
  // The Christmas look twinkles forever (pumpAndSettle would never
  // finish), so it is off unless a test asks for it.
  bool christmas = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final store = prefs ?? AppPrefs.inMemory();
  if (onboarded) await store.setBool(PrefKeys.onboardingDone, value: true);
  final bundle = content ?? realContent();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appPrefsProvider.overrideWithValue(store),
        deviceLanguageProvider.overrideWithValue(language),
        clockProvider.overrideWithValue(() => harnessNow),
        contentProvider.overrideWith((ref) => loadContent?.call() ?? Future.value(bundle)),
        weatherRepositoryProvider.overrideWithValue(
          WeatherRepository(
            client: weatherClient ?? MockClient((_) async => http.Response(_weatherBody, 200)),
            prefs: store,
            bundle: rootBundle,
          ),
        ),
        // No network/cache plugins in tests: photos are a 1x1 image.
        photoImageProvider.overrideWithValue(photos ?? (_) => MemoryImage(transparentPng)),
        christmasThemeProvider.overrideWithValue(christmas),
        ...overrides,
      ],
      child: const GlimgaApp(),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
}

/// A valid 1x1 transparent PNG.
final Uint8List transparentPng = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, //
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0B, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x60, 0x00, 0x02, 0x00,
  0x00, 0x05, 0x00, 0x01, 0x7A, 0x5E, 0xAB, 0x3F, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44,
  0xAE, 0x42, 0x60, 0x82,
]);

/// Access to the app's ProviderContainer from inside a test.
abstract final class ProviderScopeHelper {
  static ProviderContainer of(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
}

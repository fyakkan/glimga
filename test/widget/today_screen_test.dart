import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/app.dart';
import 'package:glimga/core/json.dart';
import 'package:glimga/data/app_prefs.dart';
import 'package:glimga/data/content_repository.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/data/models/content_items.dart';
import 'package:glimga/data/models/event.dart';
import 'package:glimga/data/models/place.dart';
import 'package:glimga/data/providers.dart';
import 'package:glimga/data/weather_repository.dart';
import 'package:glimga/features/onboarding/onboarding_screen.dart';
import 'package:glimga/features/suggestions/suggestions_controller.dart';
import 'package:glimga/features/suggestions/widgets/suggestion_card.dart';
import 'package:glimga/features/today/today_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Real shipped content, read synchronously so the test is deterministic.
ContentBundle _realContent() {
  String read(String f) => File('assets/data/$f').readAsStringSync();
  return ContentBundle(
    places: decodeItems(read('places.json'), Place.fromJson),
    events: decodeItems(read('events.json'), CityEvent.fromJson),
    phrases: decodeItems(read('phrases.json'), Phrase.fromJson),
  );
}

const _weatherBody = '{"current":{"temperature_2m":3.2,"weather_code":3,"is_day":1}}';

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  required Size size,
  double textScale = 1.0,
  bool onboarded = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final prefs = AppPrefs.inMemory();
  if (onboarded) await prefs.setBool(PrefKeys.onboardingDone, value: true);
  final content = _realContent();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appPrefsProvider.overrideWithValue(prefs),
        deviceLanguageProvider.overrideWithValue(AppLanguage.en),
        // Saturday 28 Nov 2026, 13:00: Christmas markets are open.
        clockProvider.overrideWithValue(() => DateTime(2026, 11, 28, 13)),
        contentProvider.overrideWith((ref) async => content),
        weatherRepositoryProvider.overrideWithValue(
          WeatherRepository(
            client: MockClient((_) async => http.Response(_weatherBody, 200)),
            prefs: prefs,
            bundle: rootBundle,
          ),
        ),
      ],
      child: const GlimgaApp(),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  const sizes = <String, Size>{
    'phone': Size(390, 844),
    'tablet portrait': Size(800, 1280),
    'tablet landscape': Size(1280, 800),
  };

  for (final entry in sizes.entries) {
    testWidgets('Today screen renders on ${entry.key} without overflow', (tester) async {
      await _pumpApp(tester, size: entry.value);

      expect(find.byType(TodayScreen), findsOneWidget);
      expect(find.text('Glimga'), findsOneWidget);
      expect(find.byType(SuggestionCard), findsWidgets);
      expect(find.textContaining('3 °C'), findsWidgets);
      expect(find.text("I'll do it!"), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('small phone with 1.3x text scale does not overflow', (tester) async {
    await _pumpApp(tester, size: const Size(320, 640), textScale: 1.3);
    expect(find.byType(SuggestionCard), findsWidgets);
    // Scroll through the whole page to lay out everything.
    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet portrait with 1.3x text scale does not overflow', (tester) async {
    await _pumpApp(tester, size: const Size(800, 1280), textScale: 1.3);
    expect(find.byType(SuggestionCard), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cold dry November afternoon shows a Christmas market first', (tester) async {
    final container = await _pumpApp(tester, size: const Size(390, 844));
    final first = container.read(suggestionsProvider).value?.suggestions.first;
    expect(first?.category, 'christmas_market');
  });

  testWidgets("tapping \"I'll do it\" saves the top card", (tester) async {
    final container = await _pumpApp(tester, size: const Size(390, 844));
    final topId = container.read(suggestionsProvider).value?.suggestions.first.id;
    await tester.ensureVisible(find.text("I'll do it!"));
    await tester.tap(find.text("I'll do it!"));
    await tester.pumpAndSettle();
    expect(container.read(savedProvider), contains(topId));
    expect(tester.takeException(), isNull);
  });

  testWidgets('"More info" opens the details sheet and closes again', (tester) async {
    await _pumpApp(tester, size: const Size(390, 844));
    await tester.tap(find.text('More info').first);
    await tester.pumpAndSettle();
    expect(find.text('Close'), findsOneWidget);
    expect(find.textContaining('Dates not yet verified'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Close'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dragging down on the More info sheet content closes the sheet', (tester) async {
    await _pumpApp(tester, size: const Size(390, 844));
    await tester.tap(find.text('More info').first);
    await tester.pumpAndSettle();
    expect(find.text('Close'), findsOneWidget);

    // Drag on the content (the "not verified" line), not on the handle.
    await tester.drag(find.textContaining('Dates not yet verified'), const Offset(0, 700));
    await tester.pumpAndSettle();
    expect(find.text('Close'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('onboarding: three steps lead to the Today screen', (tester) async {
    await _pumpApp(tester, size: const Size(390, 844), onboarded: false);
    expect(find.byType(OnboardingScreen), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    await tester.tap(find.text("No, I'm new or visiting"));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('With kids'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Let's go!"));
    await tester.pumpAndSettle();

    expect(find.byType(TodayScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

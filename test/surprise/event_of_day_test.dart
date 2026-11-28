import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/data/models/weather.dart';
import 'package:glimga/features/smile_unlock/surprise_state.dart';
import 'package:glimga/features/suggestions/engine/suggestion_engine.dart';
import 'package:glimga/features/suggestions/engine/suggestion_models.dart';
import 'package:glimga/features/suggestions/widgets/suggestion_card.dart';
import 'package:glimga/l10n/app_strings.dart';
import 'package:glimga/theme/glimga_theme.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_harness.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  const engine = SuggestionEngine();
  final content = realContent();
  const cloudy = Weather(condition: WeatherCondition.cloudy, temperatureC: 3);

  test('picks a running Christmas market in Advent', () {
    final pick = pickEventOfTheDay(
      engine: engine,
      events: content.events,
      places: content.places,
      now: DateTime(2026, 11, 28, 13),
      weather: cloudy,
    );
    expect(pick, isNotNull);
    expect(pick?.isEvent, isTrue);
    expect(pick?.suggestion.category, 'christmas_market');
    expect(pick?.suggestion.verified, isFalse);
    expect(pick?.suggestion.startMonth, 11);
  });

  test('falls back to a place when no event runs', () {
    final pick = pickEventOfTheDay(
      engine: engine,
      events: content.events,
      places: content.places,
      now: DateTime(2026, 3, 10, 12),
      weather: cloudy,
    );
    expect(pick, isNotNull);
    expect(pick?.isEvent, isFalse);
    expect(pick?.suggestion.kind, SuggestionKind.place);
  });

  test('null when there is no content', () {
    expect(
      pickEventOfTheDay(engine: engine, events: const [], places: const [], now: DateTime(2026, 3, 10), weather: cloudy),
      isNull,
    );
  });

  Suggestion event({required bool verified}) => Suggestion(
        id: 'm',
        kind: SuggestionKind.event,
        title: const LocalizedText.same('Market'),
        description: const LocalizedText(),
        category: 'christmas_market',
        durationMinutes: 60,
        free: true,
        indoor: false,
        reasons: const [WhyReason.happeningToday],
        score: 1,
        closesAt: ClockTime.tryParse('21:00'),
        verified: verified,
        startMonth: 11,
      );

  Future<void> pumpMeta(WidgetTester tester, Suggestion sug) => tester.pumpWidget(
        MaterialApp(
          theme: buildGlimgaTheme(),
          home: Scaffold(body: SuggestionMeta(suggestion: sug, strings: const AppStrings(AppLanguage.en))),
        ),
      );

  testWidgets('unverified event: vague wording, never an exact time', (tester) async {
    await pumpMeta(tester, event(verified: false));
    expect(find.text('Usually in Advent'), findsOneWidget);
    expect(find.textContaining('21:00'), findsNothing);
    expect(find.textContaining('until'), findsNothing);
  });

  testWidgets('verified event: exact closing time is allowed', (tester) async {
    await pumpMeta(tester, event(verified: true));
    expect(find.text('Today until 21:00'), findsOneWidget);
    expect(find.text('Usually in Advent'), findsNothing);
  });
}

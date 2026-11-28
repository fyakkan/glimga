import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/features/suggestions/engine/suggestion_models.dart';
import 'package:glimga/features/suggestions/widgets/suggestion_card.dart';
import 'package:glimga/l10n/app_strings.dart';
import 'package:glimga/theme/glimga_theme.dart';
import 'package:google_fonts/google_fonts.dart';


void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);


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
    expect(find.text('Open until 21:00'), findsOneWidget);
    expect(find.text('Usually in Advent'), findsNothing);
  });
}

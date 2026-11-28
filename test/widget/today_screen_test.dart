
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/features/onboarding/onboarding_screen.dart';
import 'package:glimga/features/suggestions/suggestions_controller.dart';
import 'package:glimga/features/suggestions/widgets/suggestion_card.dart';
import 'package:glimga/features/today/today_screen.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_harness.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  const sizes = <String, Size>{
    'phone': Size(390, 844),
    'tablet portrait': Size(800, 1280),
    'tablet landscape': Size(1280, 800),
  };

  for (final entry in sizes.entries) {
    testWidgets('Today screen renders on ${entry.key} without overflow', (tester) async {
      await pumpGlimga(tester, size: entry.value);

      expect(find.byType(TodayScreen), findsOneWidget);
      expect(find.text('Glimga'), findsNothing);
      expect(find.byType(SuggestionCard), findsWidgets);
      expect(find.textContaining('3 °C'), findsWidgets);
      expect(find.text("I'll do it!"), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('small phone with 1.3x text scale does not overflow', (tester) async {
    await pumpGlimga(tester, size: const Size(320, 640), textScale: 1.3);
    expect(find.byType(SuggestionCard), findsWidgets);
    // Scroll through the whole page to lay out everything.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet portrait with 1.3x text scale does not overflow', (tester) async {
    await pumpGlimga(tester, size: const Size(800, 1280), textScale: 1.3);
    expect(find.byType(SuggestionCard), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cold dry November afternoon shows a Christmas market first', (tester) async {
    final container = await pumpGlimga(tester, size: const Size(390, 844));
    final first = container.read(suggestionsProvider).value?.suggestions.first;
    expect(first?.category, 'christmas_market');
  });

  testWidgets("tapping \"I'll do it\" saves the top card", (tester) async {
    final container = await pumpGlimga(tester, size: const Size(390, 844));
    final topId = container.read(suggestionsProvider).value?.suggestions.first.id;
    await tester.ensureVisible(find.text("I'll do it!"));
    await tester.tap(find.text("I'll do it!"));
    await tester.pumpAndSettle();
    expect(container.read(savedProvider), contains(topId));
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping the card opens the details sheet and closes again', (tester) async {
    await pumpGlimga(tester, size: const Size(390, 844));
    await tester.tap(find.byKey(const Key('card-title')).hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.text('Close'), findsOneWidget);
    // Verified market: official link instead of "not verified".
    expect(find.textContaining('Dates not yet verified'), findsNothing);
    expect(find.text('More on muenchen.de'), findsOneWidget);
    await tester.ensureVisible(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Close'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dragging down on the details sheet content closes the sheet', (tester) async {
    await pumpGlimga(tester, size: const Size(390, 844));
    await tester.tap(find.byKey(const Key('card-title')).hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.text('Close'), findsOneWidget);

    // Drag on the content (the title), not on the handle.
    await tester.drag(find.byKey(const Key('sheet-title')), const Offset(0, 700));
    await tester.pumpAndSettle();
    expect(find.text('Close'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('onboarding: three steps lead to the Today screen', (tester) async {
    await pumpGlimga(tester, size: const Size(390, 844), onboarded: false);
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

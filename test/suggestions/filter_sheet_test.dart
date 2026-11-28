import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/app_prefs.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/data/providers.dart';
import 'package:glimga/features/suggestions/engine/suggestion_models.dart';
import 'package:glimga/features/suggestions/suggestions_controller.dart';
import 'package:glimga/features/suggestions/widgets/filters_panel.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_harness.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  ProviderContainer containerWith(AppPrefs prefs) {
    final c = ProviderContainer(overrides: [
      appPrefsProvider.overrideWithValue(prefs),
      deviceLanguageProvider.overrideWithValue(AppLanguage.en),
    ]);
    addTearDown(c.dispose);
    return c;
  }

  test('filters persist across app starts until changed', () async {
    final prefs = AppPrefs.inMemory();
    final first = containerWith(prefs);
    final f = first.read(filtersProvider.notifier);
    f.setTime(TimeBudget.short);
    f.toggleCompany(Company.kids);
    f.setFreeOnly(freeOnly: true);
    await Future<void>.delayed(Duration.zero);

    final restarted = containerWith(prefs);
    expect(
      restarted.read(filtersProvider),
      const SuggestionFilters(time: TimeBudget.short, company: Company.kids, freeOnly: true),
    );
    // Clearing the company is remembered too (not replaced by onboarding).
    restarted.read(filtersProvider.notifier).toggleCompany(Company.kids);
    await Future<void>.delayed(Duration.zero);
    await prefs.setString(PrefKeys.defaultCompany, Company.friends.name);
    expect(containerWith(prefs).read(filtersProvider).company, isNull);
  });

  test('onboarding company is only the starting value', () async {
    final prefs = AppPrefs.inMemory();
    await prefs.setString(PrefKeys.defaultCompany, Company.partner.name);
    expect(containerWith(prefs).read(filtersProvider).company, Company.partner);
  });

  testWidgets('Today: no filter row; the button opens the sheet, re-ranks live, shows a dot', (tester) async {
    final container = await pumpGlimga(tester, size: const Size(390, 844));
    expect(find.byType(FiltersPanel), findsNothing);
    final button = find.byKey(const Key('filters-button'));
    expect(tester.getSize(button).width, greaterThanOrEqualTo(48));
    expect(find.byKey(const Key('filters-badge')), findsNothing);
    final before = container.read(suggestionsProvider).value?.suggestions.map((e) => e.id).toList();

    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byType(FiltersPanel), findsOneWidget);
    await tester.tap(find.text('Free today'));
    await tester.pumpAndSettle();
    // Deck re-ranked while the sheet is still open.
    final after = container.read(suggestionsProvider).value?.suggestions.map((e) => e.id).toList();
    expect(after, isNot(before));
    expect(container.read(suggestionsProvider).value?.suggestions.every((s) => s.free), isTrue);

    await tester.ensureVisible(find.byKey(const Key('filters-apply')));
    await tester.tap(find.byKey(const Key('filters-apply')));
    await tester.pumpAndSettle();
    expect(find.byType(FiltersPanel), findsNothing);
    expect(find.byKey(const Key('filters-badge')), findsOneWidget);

    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('filters-reset')));
    await tester.tap(find.byKey(const Key('filters-reset')));
    await tester.pumpAndSettle();
    expect(container.read(filtersProvider), const SuggestionFilters());
    expect(tester.takeException(), isNull);
  });

  testWidgets('filter sheet: German at 1.3x on a small phone without overflow', (tester) async {
    await pumpGlimga(tester, size: const Size(360, 740), textScale: 1.3, language: AppLanguage.de);
    await tester.tap(find.byKey(const Key('filters-button')));
    await tester.pumpAndSettle();
    expect(find.text('Anwenden'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

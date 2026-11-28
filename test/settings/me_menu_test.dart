import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/features/settings/me_screen.dart';
import 'package:glimga/features/settings/settings_controller.dart';
import 'package:glimga/features/suggestions/suggestions_controller.dart';
import 'package:glimga/features/suggestions/widgets/filters_panel.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_harness.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> openMe(WidgetTester tester) async {
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
  }

  testWidgets('Me is a grouped menu: counter, big rows, no licence text', (tester) async {
    await pumpGlimga(tester, size: const Size(390, 844));
    await openMe(tester);
    expect(find.textContaining('this week'), findsOneWidget);
    for (final k in ['me-saved', 'me-filters', 'me-language', 'me-local', 'me-credits', 'me-about']) {
      final row = find.byKey(Key(k));
      await tester.ensureVisible(row);
      expect(tester.getSize(row).height, greaterThanOrEqualTo(56), reason: k);
    }
    expect(find.textContaining('Licence'), findsNothing);
    expect(find.textContaining('CC BY'), findsNothing);
    expect(find.text('With kids'), findsNothing, reason: 'company setting moved to the filter sheet');
  });

  testWidgets('Saved ideas, Filters, Language and About open from the menu', (tester) async {
    final container = await pumpGlimga(tester, size: const Size(390, 844));
    await container.read(savedProvider.notifier).save('monopteros');
    await openMe(tester);

    await tester.tap(find.byKey(const Key('me-saved')));
    await tester.pumpAndSettle();
    expect(find.byType(SavedIdeasPage), findsOneWidget);
    expect(find.text('Monopteros in the English Garden'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('me-filters')));
    await tester.pumpAndSettle();
    expect(find.byType(FiltersPanel), findsOneWidget);
    await tester.tap(find.byKey(const Key('filters-apply')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('me-language')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('language-de')));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).language, AppLanguage.de);
    expect(find.text('Sprache'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('me-about')));
    await tester.tap(find.byKey(const Key('me-about')));
    await tester.pumpAndSettle();
    expect(find.byType(AboutPage), findsOneWidget);
    expect(find.textContaining('nur auf deinem Handy'), findsOneWidget);
    expect(find.textContaining('OpenStreetMap'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Me menu in German at 1.3x on a small phone: no overflow', (tester) async {
    await pumpGlimga(tester, size: const Size(360, 740), textScale: 1.3, language: AppLanguage.de);
    await tester.tap(find.text('Ich'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -1500));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('me-about')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

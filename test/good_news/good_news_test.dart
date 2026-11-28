import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/content_repository.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/data/models/content_items.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:glimga/features/good_news/good_news_card.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_harness.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> showNews(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.byType(GoodNewsCard),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  GoodNewsItem item(
    String id, {
    bool sample = false,
    String url = '',
    DateTime? date,
  }) => GoodNewsItem(
    id: id,
    headline: LocalizedText.same('Headline $id'),
    summary: LocalizedText.same('Summary $id'),
    source: 'Source $id',
    url: url,
    date: date,
    sample: sample,
  );

  test('shipped items are real: no samples, https source link, recent', () {
    final news = realContent().goodNews;
    expect(news.length, inInclusiveRange(3, 5));
    for (final n in news) {
      expect(n.sample, isFalse, reason: n.id);
      expect(n.url, startsWith('https://'), reason: n.id);
      expect(n.source, isNotEmpty, reason: n.id);
      expect(n.summary.de, isNotEmpty, reason: n.id);
      expect(n.summary.en, isNotEmpty, reason: n.id);
      final date = n.date;
      expect(date, isNotNull, reason: n.id);
      // Picked within a week of the data date (2026-11-28).
      expect(date?.isAfter(DateTime(2026, 11, 20)), isTrue, reason: n.id);
    }
  });

  test('pickGoodNews: newest three, undated last', () {
    final picked = pickGoodNews([
      item('old', date: DateTime(2026, 1, 1)),
      item('none'),
      item('new', date: DateTime(2026, 11, 28)),
      item('mid', date: DateTime(2026, 6, 1)),
    ]);
    expect(picked.map((n) => n.id), ['new', 'mid', 'old']);
  });

  testWidgets('sample items show a visible Sample label, 3 items only', (
    tester,
  ) async {
    final content = ContentBundle(
      places: realContent().places,
      goodNews: [for (final id in ['s1', 's2', 's3', 's4']) item(id, sample: true, date: DateTime(2026, 11, 28))],
    );
    await pumpGlimga(tester, size: const Size(390, 844), content: content);
    await showNews(tester);
    expect(find.text('3 good things in Munich today'), findsOneWidget);
    expect(find.text('Sample'), findsNWidgets(3));
    expect(
      find.text('Samples, not real news. Real items are coming soon.'),
      findsOneWidget,
    );
    // Sample items have no URL, so no Read link.
    expect(find.text('Read'), findsNothing);
  });

  testWidgets('real items: no Sample label, Read link present', (tester) async {
    final content = ContentBundle(
      places: realContent().places,
      goodNews: [
        item(
          'a',
          url: 'https://www.muenchen.de/x',
          date: DateTime(2026, 11, 28),
        ),
      ],
    );
    await pumpGlimga(tester, size: const Size(390, 844), content: content);
    await showNews(tester);
    expect(find.text('Headline a'), findsOneWidget);
    expect(find.text('Sample'), findsNothing);
    expect(find.text('Read'), findsOneWidget);
    expect(find.text('Source: Source a'), findsOneWidget);
  });

  testWidgets('empty state', (tester) async {
    await pumpGlimga(
      tester,
      size: const Size(390, 844),
      content: const ContentBundle(),
    );
    await showNews(tester);
    expect(find.byKey(const Key('news-empty')), findsOneWidget);
    expect(find.text('No good news cached yet.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('error state with Try again', (tester) async {
    await pumpGlimga(
      tester,
      size: const Size(390, 844),
      overrides: [
        goodNewsProvider.overrideWithValue(
          AsyncValue.error(StateError('broken'), StackTrace.empty),
        ),
      ],
    );
    await showNews(tester);
    expect(find.byKey(const Key('news-error')), findsOneWidget);
    expect(find.text('Try again'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('German at 1.3x on a small phone: no overflow', (tester) async {
    await pumpGlimga(
      tester,
      size: const Size(360, 740),
      textScale: 1.3,
      language: AppLanguage.de,
    );
    await showNews(tester);
    // The real shipped items, in German, with their Read links.
    expect(find.text('160 Jahre Freiwillige Feuerwehr München'), findsOneWidget);
    expect(find.text('Beispiel'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

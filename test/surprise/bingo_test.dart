import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/data/models/content_items.dart';
import 'package:glimga/features/smile_unlock/surprise_state.dart';

import '../app_harness.dart';

void main() {
  final items = realContent().bingoItems;
  final dec12 = DateTime(2026, 12, 12);

  List<String> ids(List<BingoItem> card) => card.map((i) => i.id).toList();

  test('card has 9 unique items', () {
    final card = pickBingoCard(items, dec12);
    expect(card, hasLength(9));
    expect(ids(card).toSet(), hasLength(9));
  });

  test('deterministic for the same date, different on the next date', () {
    expect(ids(pickBingoCard(items, dec12)), ids(pickBingoCard(items, DateTime(2026, 12, 12, 23, 59))));
    expect(ids(pickBingoCard(items, dec12)), isNot(ids(pickBingoCard(items, DateTime(2026, 12, 13)))));
  });

  test('season filter: only in-season or all-year items when enough exist', () {
    for (final date in [dec12, DateTime(2026, 7, 18), DateTime(2026, 4, 2)]) {
      final season = Season.ofDate(date);
      final card = pickBingoCard(items, date);
      for (final item in card) {
        expect(item.seasons.isEmpty || item.seasons.contains(season), isTrue, reason: '${item.id} on $date');
      }
    }
    // A summer-only item never appears in winter.
    final winterIds = {for (var d = 1; d <= 28; d++) ...ids(pickBingoCard(items, DateTime(2027, 2, d)))};
    expect(winterIds, isNot(contains('isar-swimmer')));
  });

  test('falls back to other items when the season has too few', () {
    final few = [
      for (var i = 0; i < 3; i++) BingoItem(id: 'w$i', text: const LocalizedText.same('w'), seasons: const {Season.winter}),
      for (var i = 0; i < 10; i++) BingoItem(id: 's$i', text: const LocalizedText.same('s'), seasons: const {Season.summer}),
    ];
    final card = pickBingoCard(few, dec12);
    expect(card, hasLength(9));
    expect(ids(card).take(3).every((id) => id.startsWith('w')), isTrue);
  });

  test('lines: rows, columns, diagonals and full card', () {
    final card = pickBingoCard(items, dec12);
    Set<String> pick(List<int> idx) => {for (final i in idx) card[i].id};
    expect(completedLines(card, {}), 0);
    expect(completedLines(card, pick([0, 1, 2])), 1);
    expect(completedLines(card, pick([0, 4, 8])), 1);
    expect(completedLines(card, pick([0, 1, 2, 3, 6])), 2);
    expect(completedLines(card, pick([0, 1, 2, 3, 4, 5, 6, 7, 8])), 8);
  });

  test('empty pool gives an empty card', () {
    expect(pickBingoCard(const [], dec12), isEmpty);
  });
}

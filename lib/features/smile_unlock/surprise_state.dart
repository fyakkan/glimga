import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/app_prefs.dart';
import '../../data/content_repository.dart';
import '../../data/models/common.dart';
import '../../data/models/content_items.dart';
import '../../data/models/event.dart';
import '../../data/models/place.dart';
import '../../data/models/weather.dart';
import '../../data/providers.dart';
import '../suggestions/engine/suggestion_engine.dart';
import '../suggestions/engine/suggestion_models.dart';
import '../suggestions/suggestions_controller.dart';

// ---------------------------------------------------------------------------
// Unlock (lasts for the day)
// ---------------------------------------------------------------------------

class SurpriseUnlock {
  const SurpriseUnlock({this.dateKey, this.strength = 0});

  /// Day the surprise was unlocked ("2026-11-28"), or null.
  final String? dateKey;

  /// 0 (skipped) .. 1 (huge smile): how much confetti to show.
  final double strength;
}

class SurpriseUnlockController extends Notifier<SurpriseUnlock> {
  @override
  SurpriseUnlock build() {
    final prefs = ref.watch(appPrefsProvider);
    final key = prefs.getString(PrefKeys.smileUnlockedDate);
    final strength = double.tryParse(prefs.getString(PrefKeys.smileStrength) ?? '') ?? 0;
    return SurpriseUnlock(dateKey: key, strength: strength);
  }

  Future<void> unlock({required double strength}) async {
    final key = dateKey(ref.read(effectiveNowProvider));
    final s = strength.clamp(0.0, 1.0);
    state = SurpriseUnlock(dateKey: key, strength: s);
    final prefs = ref.read(appPrefsProvider);
    await prefs.setString(PrefKeys.smileUnlockedDate, key);
    await prefs.setString(PrefKeys.smileStrength, s.toStringAsFixed(2));
  }

  Future<void> lock() async {
    state = const SurpriseUnlock();
    await ref.read(appPrefsProvider).remove(PrefKeys.smileUnlockedDate);
  }
}

final surpriseUnlockProvider =
    NotifierProvider<SurpriseUnlockController, SurpriseUnlock>(SurpriseUnlockController.new);

/// True when the surprise was unlocked for the (effective) current day.
final surpriseUnlockedTodayProvider = Provider<bool>((ref) {
  final unlock = ref.watch(surpriseUnlockProvider);
  return unlock.dateKey != null && unlock.dateKey == dateKey(ref.watch(effectiveNowProvider));
});

// ---------------------------------------------------------------------------
// Bingo of the day
// ---------------------------------------------------------------------------

/// Nine items for [date]: same card for everyone on that day, a different
/// one the next day. Items for the current season come first; all-year
/// items (empty seasons) always qualify.
List<BingoItem> pickBingoCard(List<BingoItem> all, DateTime date, {int size = 9}) {
  if (all.isEmpty) return const [];
  final season = Season.ofDate(date);
  int byId(BingoItem a, BingoItem b) => a.id.compareTo(b.id);
  final eligible = all.where((i) => i.seasons.isEmpty || i.seasons.contains(season)).toList()..sort(byId);
  final rest = all.where((i) => !(i.seasons.isEmpty || i.seasons.contains(season))).toList()..sort(byId);
  final random = math.Random(date.year * 10000 + date.month * 100 + date.day);
  eligible.shuffle(random);
  rest.shuffle(random);
  return [...eligible, ...rest].take(size).toList(growable: false);
}

const List<List<int>> bingoLines = [
  [0, 1, 2], [3, 4, 5], [6, 7, 8], // rows
  [0, 3, 6], [1, 4, 7], [2, 5, 8], // columns
  [0, 4, 8], [2, 4, 6], // diagonals
];

/// Number of complete lines on a 3x3 card.
int completedLines(List<BingoItem> card, Set<String> checked) {
  if (card.length != 9) return 0;
  return bingoLines.where((line) => line.every((i) => checked.contains(card[i].id))).length;
}

enum BingoCelebration { none, line, fullCard }

final bingoCardProvider = Provider<List<BingoItem>>((ref) {
  final items = ref.watch(contentProvider).value?.bingoItems ?? const <BingoItem>[];
  return pickBingoCard(items, ref.watch(effectiveNowProvider));
});

/// Checked item ids for today's card, stored per date.
class BingoController extends Notifier<Set<String>> {
  String get _key => PrefKeys.bingoCheckedPrefix + dateKey(ref.read(effectiveNowProvider));

  @override
  Set<String> build() {
    final day = dateKey(ref.watch(effectiveNowProvider));
    final raw = ref.watch(appPrefsProvider).getStringList(PrefKeys.bingoCheckedPrefix + day);
    return (raw ?? const <String>[]).toSet();
  }

  /// Toggles [id] and reports a new line or a full card.
  Future<BingoCelebration> toggle(String id) async {
    final card = ref.read(bingoCardProvider);
    final before = completedLines(card, state);
    final next = {...state};
    if (!next.remove(id)) next.add(id);
    state = next;
    await ref.read(appPrefsProvider).setStringList(_key, next.toList());
    final after = completedLines(card, next);
    if (card.length == 9 && card.every((i) => next.contains(i.id))) return BingoCelebration.fullCard;
    return after > before ? BingoCelebration.line : BingoCelebration.none;
  }
}

final bingoCheckedProvider = NotifierProvider<BingoController, Set<String>>(BingoController.new);

// ---------------------------------------------------------------------------
// Event of the day
// ---------------------------------------------------------------------------

class DayPick {
  const DayPick({required this.suggestion, required this.context, required this.isEvent});

  final Suggestion suggestion;
  final SuggestionContext context;

  /// False when no event runs today and a place is shown instead.
  final bool isEvent;
}

/// Best event running today (via the suggestion engine); otherwise the best
/// place as a fallback; null only if there is no content at all.
DayPick? pickEventOfTheDay({
  required SuggestionEngine engine,
  required List<CityEvent> events,
  required List<Place> places,
  required DateTime now,
  required Weather weather,
}) {
  final ctx = SuggestionContext(
    now: now,
    weather: weather,
    filters: const SuggestionFilters(time: TimeBudget.day),
  );
  final eventPicks = engine.suggest(places: const [], events: events, context: ctx);
  if (eventPicks.isNotEmpty) return DayPick(suggestion: eventPicks.first, context: ctx, isEvent: true);
  final placePicks = engine.suggest(places: places, events: const [], context: ctx);
  if (placePicks.isNotEmpty) return DayPick(suggestion: placePicks.first, context: ctx, isEvent: false);
  return null;
}

final eventOfTheDayProvider = Provider<DayPick?>((ref) {
  final content = ref.watch(contentProvider).value ?? const ContentBundle();
  return pickEventOfTheDay(
    engine: ref.watch(suggestionEngineProvider),
    events: content.events,
    places: content.places,
    now: ref.watch(effectiveNowProvider),
    weather: ref.watch(effectiveWeatherProvider) ?? Weather.fallback,
  );
});

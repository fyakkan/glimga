import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/data/models/weather.dart';
import 'package:glimga/features/suggestions/engine/suggestion_engine.dart';
import 'package:glimga/features/suggestions/engine/suggestion_models.dart';

import '../helpers.dart';

void main() {
  const engine = SuggestionEngine();
  final dry = weather(WeatherCondition.cloudy, 12);

  final places = [
    place('quick-free', duration: 20, free: true),
    place('quick-paid', duration: 30, free: false),
    place('two-hours-kids', duration: 120, suitableFor: {Company.kids, Company.grandparents}),
    place('long-paid', duration: 240, free: false, suitableFor: {Company.friends, Company.partner}),
    place('everyone', duration: 60),
  ];

  List<String> run(SuggestionFilters filters) => engine
      .suggest(places: places, events: const [], context: ctx(winterNoon, dry, filters: filters))
      .map((s) => s.id)
      .toList();

  test('time budget: 30 min allows up to 45 min', () {
    expect(run(const SuggestionFilters(time: TimeBudget.short)), unorderedEquals(['quick-free', 'quick-paid']));
  });

  test('time budget: 2 h allows up to 3 h', () {
    expect(
      run(const SuggestionFilters()),
      unorderedEquals(['quick-free', 'quick-paid', 'two-hours-kids', 'everyone']),
    );
  });

  test('time budget: whole day allows everything and prefers longer things', () {
    final result = run(const SuggestionFilters(time: TimeBudget.day));
    expect(result, hasLength(5));
    expect(result.first, 'long-paid');
  });

  test('free only', () {
    final result = run(const SuggestionFilters(time: TimeBudget.day, freeOnly: true));
    expect(result, unorderedEquals(['quick-free', 'two-hours-kids', 'everyone']));
  });

  test('company: places without a list fit everyone', () {
    final result = run(const SuggestionFilters(time: TimeBudget.day, company: Company.kids));
    expect(result, unorderedEquals(['quick-free', 'quick-paid', 'two-hours-kids', 'everyone']));
    expect(result.first, 'two-hours-kids', reason: 'explicit match gets a bonus');
  });

  test('combination: kids + free + 30 min', () {
    expect(
      run(const SuggestionFilters(time: TimeBudget.short, company: Company.kids, freeOnly: true)),
      ['quick-free'],
    );
  });

  test('combination: partner + 2 h + free', () {
    expect(
      run(const SuggestionFilters(company: Company.partner, freeOnly: true)),
      unorderedEquals(['quick-free', 'everyone']),
    );
  });

  test('combination with no match returns an empty list (UI shows empty state)', () {
    final none = engine.suggest(
      places: [place('paid-long', duration: 300, free: false)],
      events: const [],
      context: ctx(winterNoon, dry, filters: const SuggestionFilters(time: TimeBudget.short, freeOnly: true)),
    );
    expect(none, isEmpty);
  });

  test('copyWith can clear the company', () {
    const f = SuggestionFilters(company: Company.kids);
    expect(f.copyWith(company: () => null).company, isNull);
    expect(f.copyWith(freeOnly: true).company, Company.kids);
  });
}

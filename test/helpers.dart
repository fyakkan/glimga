import 'package:glimga/data/models/common.dart';
import 'package:glimga/data/models/event.dart';
import 'package:glimga/data/models/place.dart';
import 'package:glimga/data/models/weather.dart';
import 'package:glimga/features/suggestions/engine/suggestion_models.dart';

Place place(
  String id, {
  bool indoor = false,
  bool free = true,
  int duration = 60,
  String category = 'park',
  Set<Company> suitableFor = const {},
  Set<Season> seasons = const {},
  bool goodAfterDark = false,
  OpeningHours hours = const OpeningHours(),
}) =>
    Place(
      id: id,
      name: LocalizedText.same(id),
      description: const LocalizedText(),
      category: category,
      indoor: indoor,
      free: free,
      durationMinutes: duration,
      suitableFor: suitableFor,
      seasons: seasons,
      goodAfterDark: goodAfterDark,
      hours: hours,
    );

CityEvent market(
  String id, {
  DateTime? start,
  DateTime? end,
  String opens = '10:00',
  String closes = '21:00',
}) =>
    CityEvent(
      id: id,
      name: LocalizedText.same(id),
      description: const LocalizedText(),
      category: 'christmas_market',
      startDate: start ?? DateTime(2026, 11, 23),
      endDate: end ?? DateTime(2026, 12, 24),
      durationMinutes: 60,
      hours: OpeningHours(
        opensAt: ClockTime.tryParse(opens),
        closesAt: ClockTime.tryParse(closes),
      ),
    );

Weather weather(WeatherCondition condition, double temp) =>
    Weather(condition: condition, temperatureC: temp);

SuggestionContext ctx(
  DateTime now,
  Weather w, {
  SuggestionFilters filters = const SuggestionFilters(time: TimeBudget.day),
}) =>
    SuggestionContext(now: now, weather: w, filters: filters);

/// Saturday 28 Nov 2026, 13:00 - daylight, Christmas season.
final DateTime winterNoon = DateTime(2026, 11, 28, 13);

/// Saturday 18 July 2026, 14:00 - summer afternoon.
final DateTime summerAfternoon = DateTime(2026, 7, 18, 14);

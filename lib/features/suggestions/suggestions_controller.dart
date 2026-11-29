import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/sun.dart';
import '../../data/app_prefs.dart';
import '../../data/models/common.dart';
import '../../data/models/weather.dart';
import '../../data/providers.dart';
import '../settings/settings_controller.dart';
import '../today/weather_controller.dart';
import 'engine/suggestion_engine.dart';
import 'engine/suggestion_models.dart';

// ---------------------------------------------------------------------------
// Filters
// ---------------------------------------------------------------------------

/// Time, company and "Free today". Persisted until the user changes them
/// in the filter sheet; the company starts as the onboarding answer.
class FiltersController extends Notifier<SuggestionFilters> {
  AppPrefs get _prefs => ref.read(appPrefsProvider);

  @override
  SuggestionFilters build() {
    final prefs = ref.watch(appPrefsProvider);
    final savedCompany = prefs.getString(PrefKeys.filterCompany);
    return SuggestionFilters(
      time: TimeBudget.values.asNameMap()[prefs.getString(PrefKeys.filterTime)] ?? TimeBudget.medium,
      // 'none' = the user cleared it; missing = never touched (onboarding).
      company: savedCompany == null
          ? ref.watch(settingsProvider.select((s) => s.defaultCompany))
          : Company.tryParse(savedCompany),
      freeOnly: prefs.getBool(PrefKeys.filterFreeOnly) ?? false,
    );
  }

  Future<void> _persist() async {
    final f = state;
    await _prefs.setString(PrefKeys.filterTime, f.time.name);
    await _prefs.setString(PrefKeys.filterCompany, f.company?.name ?? 'none');
    await _prefs.setBool(PrefKeys.filterFreeOnly, value: f.freeOnly);
  }

  void _set(SuggestionFilters next) {
    state = next;
    _persist().ignore();
  }

  void setTime(TimeBudget time) => _set(state.copyWith(time: time));

  /// Tapping the selected company again clears it.
  void toggleCompany(Company company) => _set(state.copyWith(company: () => state.company == company ? null : company));

  void setFreeOnly({required bool freeOnly}) => _set(state.copyWith(freeOnly: freeOnly));

  void reset() => _set(const SuggestionFilters());
}

/// Whether any filter differs from the defaults (badge on the filter button).
bool filtersActive(SuggestionFilters f) => f != const SuggestionFilters();

final filtersProvider =
    NotifierProvider<FiltersController, SuggestionFilters>(FiltersController.new);

// ---------------------------------------------------------------------------
// Hidden demo switch (long-press the logo)
// ---------------------------------------------------------------------------

enum WeatherPreset { sun, rain, snow }

enum DatePreset { summer, christmas }

enum TimePreset { evening }

/// Christmas look: null = automatic by date.
enum ThemePreset { christmasOn, christmasOff }

/// Start point for routes: null = the real location.
enum LocationPreset { marienplatz }

class DemoState {
  const DemoState({this.weather, this.date, this.time, this.theme, this.location});

  final WeatherPreset? weather;
  final DatePreset? date;
  final TimePreset? time;
  final ThemePreset? theme;
  final LocationPreset? location;

  /// Data presets only (the look alone does not show the demo banner).
  bool get isActive => weather != null || date != null || time != null;
}

class DemoController extends Notifier<DemoState> {
  @override
  DemoState build() => const DemoState();

  void setWeather(WeatherPreset? preset) =>
      state = DemoState(weather: preset, date: state.date, time: state.time, theme: state.theme, location: state.location);

  void setDate(DatePreset? preset) =>
      state = DemoState(weather: state.weather, date: preset, time: state.time, theme: state.theme, location: state.location);

  void setTime(TimePreset? preset) =>
      state = DemoState(weather: state.weather, date: state.date, time: preset, theme: state.theme, location: state.location);

  void setLocation(LocationPreset? preset) => state = DemoState(
        weather: state.weather,
        date: state.date,
        time: state.time,
        theme: state.theme,
        location: preset,
      );

  void setTheme(ThemePreset? preset) =>
      state = DemoState(weather: state.weather, date: state.date, time: state.time, theme: preset, location: state.location);

  void reset() => state = const DemoState();
}

final demoProvider = NotifierProvider<DemoController, DemoState>(DemoController.new);

/// Applies demo presets to a real time. Keeps the wall-clock time unless the
/// evening preset is set (then: 45 minutes before sunset, "getting dark").
DateTime applyDemoTime(DateTime real, DemoState demo) {
  var date = switch (demo.date) {
    DatePreset.summer => DateTime(real.year, 7, 18, real.hour, real.minute),
    DatePreset.christmas => DateTime(real.year, 12, 12, real.hour, real.minute),
    null => real,
  };
  if (demo.time == TimePreset.evening) {
    date = sunTimesForMunich(date).sunset.subtract(const Duration(minutes: 45));
  }
  return date;
}

/// Simulated weather that matches the season: sun is warm in summer and
/// crisp in winter, so the demo always shows a sensible rule.
Weather demoWeather(WeatherPreset preset, DateTime date) {
  final season = Season.ofDate(date);
  return switch (preset) {
    WeatherPreset.sun => Weather(
        condition: WeatherCondition.clear,
        temperatureC: switch (season) {
          Season.summer => 27,
          Season.winter => 2,
          Season.autumn => isChristmasSeason(date) ? 3 : 15,
          Season.spring => 17,
        },
      ),
    WeatherPreset.rain => Weather(
        condition: WeatherCondition.rain,
        temperatureC: season == Season.summer ? 17 : 6,
      ),
    WeatherPreset.snow => const Weather(
        condition: WeatherCondition.snow,
        temperatureC: -2,
      ),
  };
}

// ---------------------------------------------------------------------------
// Time
// ---------------------------------------------------------------------------

/// Real "now", refreshed when the app resumes or the user pulls to refresh.
class NowController extends Notifier<DateTime> {
  @override
  DateTime build() => ref.watch(clockProvider)();

  void refresh() => state = ref.read(clockProvider)();
}

final nowProvider = NotifierProvider<NowController, DateTime>(NowController.new);

/// "Now" including demo presets. Use this everywhere in the UI.
final effectiveNowProvider = Provider<DateTime>(
  (ref) => applyDemoTime(ref.watch(nowProvider), ref.watch(demoProvider)),
);

/// Weather including demo presets; `null` only while the very first request
/// on a fresh install is running.
final effectiveWeatherProvider = Provider<Weather?>((ref) {
  final preset = ref.watch(demoProvider.select((d) => d.weather));
  if (preset != null) return demoWeather(preset, ref.watch(effectiveNowProvider));
  return ref.watch(weatherProvider.select((w) => w.result?.weather));
});

// ---------------------------------------------------------------------------
// Suggestions
// ---------------------------------------------------------------------------

class SuggestionResult {
  const SuggestionResult({required this.suggestions, required this.context});

  final List<Suggestion> suggestions;
  final SuggestionContext context;
}

final suggestionEngineProvider = Provider<SuggestionEngine>((ref) => const SuggestionEngine());

/// Ranked suggestions for right now. Loading until content and the first
/// weather are available; never an error (content loading never fails).
final suggestionsProvider = Provider<AsyncValue<SuggestionResult>>((ref) {
  final content = ref.watch(contentProvider);
  final weather = ref.watch(effectiveWeatherProvider);
  final now = ref.watch(effectiveNowProvider);
  final filters = ref.watch(filtersProvider);
  final engine = ref.watch(suggestionEngineProvider);

  return switch (content) {
    AsyncData(:final value) when weather != null => () {
        final ctx = SuggestionContext(now: now, weather: weather, filters: filters);
        return AsyncValue<SuggestionResult>.data(
          SuggestionResult(
            suggestions: engine.suggest(
              places: value.places,
              events: value.events,
              context: ctx,
            ),
            context: ctx,
          ),
        );
      }(),
    AsyncError(:final error, :final stackTrace) =>
      AsyncValue<SuggestionResult>.error(error, stackTrace),
    _ => const AsyncValue<SuggestionResult>.loading(),
  };
});

/// Bumped by "Start today fresh": the Today deck starts again at card 1.
class DeckReset extends Notifier<int> {
  @override
  int build() => 0;

  void reset() => state++;
}

final deckResetProvider = NotifierProvider<DeckReset, int>(DeckReset.new);

// ---------------------------------------------------------------------------
// Saved ("I'll do it")
// ---------------------------------------------------------------------------

class SavedController extends Notifier<List<String>> {
  @override
  List<String> build() =>
      ref.watch(appPrefsProvider).getStringList(PrefKeys.savedSuggestions) ?? const [];

  Future<void> save(String id) async {
    if (state.contains(id)) return;
    state = [id, ...state];
    await ref.read(appPrefsProvider).setStringList(PrefKeys.savedSuggestions, state);
  }

  Future<void> remove(String id) async {
    state = state.where((s) => s != id).toList(growable: false);
    await ref.read(appPrefsProvider).setStringList(PrefKeys.savedSuggestions, state);
  }
}

final savedProvider = NotifierProvider<SavedController, List<String>>(SavedController.new);

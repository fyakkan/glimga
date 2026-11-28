import '../../../core/sun.dart';
import '../../../data/fallback_photos.dart';
import '../../../data/models/common.dart';
import '../../../data/models/event.dart';
import '../../../data/models/place.dart';
import 'suggestion_models.dart';

/// Rule-based "what to do today in Munich" engine. Pure Dart, no AI.
///
/// 1. Hard filters remove what does not fit at all (closed, wrong season,
///    outdoor in rain/snow, outdoor after dark, too long, not free, wrong
///    company).
/// 2. Scoring ranks the rest by weather, season, time of day and filters.
/// 3. A small per-day jitter keeps the order fresh from day to day while
///    staying stable within a day.
class SuggestionEngine {
  const SuggestionEngine();

  static const String christmasMarket = 'christmas_market';
  static const Set<String> waterCategories = {'water', 'beergarden'};

  List<Suggestion> suggest({
    required List<Place> places,
    required List<CityEvent> events,
    required SuggestionContext context,
  }) {
    final out = <Suggestion>[];
    for (final place in places) {
      final s = _evaluate(_Candidate.fromPlace(place), context);
      if (s != null) out.add(s);
    }
    for (final event in events) {
      if (!event.runsOn(context.now)) continue;
      final s = _evaluate(_Candidate.fromEvent(event), context);
      if (s != null) out.add(s);
    }
    out.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : a.id.compareTo(b.id);
    });
    // Every card gets a photo: its own, else a general Munich view, never
    // the same view on two cards in a row.
    return assignFallbackPhotos(
      out,
      photoOf: (s) => s.photo,
      idOf: (s) => s.id,
      withPhoto: (s, photo) => s.withPhoto(photo),
    );
  }

  /// The card for one saved place or event, also when it would not be
  /// suggested right now (closed, weather, filters): same title, timing
  /// and photo (own, else the deterministic Munich view for its id).
  Suggestion? describe({Place? place, CityEvent? event, required SuggestionContext context}) {
    final candidate = place != null
        ? _Candidate.fromPlace(place)
        : (event != null ? _Candidate.fromEvent(event) : null);
    if (candidate == null) return null;
    final s = _evaluate(candidate, context, hardFilters: false);
    if (s == null) return null;
    return assignFallbackPhotos(
      [s],
      photoOf: (x) => x.photo,
      idOf: (x) => x.id,
      withPhoto: (x, photo) => x.withPhoto(photo),
    ).first;
  }

  Suggestion? _evaluate(_Candidate c, SuggestionContext ctx, {bool hardFilters = true}) {
    // Today's hours (Sunday hours, Christmas Eve, a single closed day...).
    final hours = c.hours.on(ctx.now);
    if (hardFilters && _filteredOut(c, ctx, hours)) return null;

    // ---------- Scoring ----------
    return _score(c, ctx, hours);
  }

  /// Hard filters: true when [c] must not be suggested right now.
  bool _filteredOut(_Candidate c, SuggestionContext ctx, OpeningHours hours) {
    final condition = ctx.weather.condition;
    final filters = ctx.filters;
    final daylight = ctx.daylight;
    if (c.seasons.isNotEmpty && !c.seasons.contains(ctx.season)) return true;
    if (hours.isClosedOn(ctx.now)) return true;
    final minutesLeft = hours.minutesUntilClose(ctx.now);
    if (minutesLeft != null) {
      final needed = c.durationMinutes < 45 ? c.durationMinutes : 45;
      if (minutesLeft < needed) return true;
    }
    // Rain or snow: indoor only.
    if (!c.indoor && (condition.isWet || condition.isSnow)) return true;
    // After dark: outdoor only if it is nice in the dark (markets, squares).
    if (!c.indoor && daylight == DaylightPhase.dark && !c.goodAfterDark) {
      return true;
    }
    if (c.durationMinutes > filters.time.maxDurationMinutes) return true;
    if (filters.freeOnly && !c.free) return true;
    final company = filters.company;
    if (company != null &&
        c.suitableFor.isNotEmpty &&
        !c.suitableFor.contains(company)) {
      return true;
    }
    return false;
  }

  Suggestion _score(_Candidate c, SuggestionContext ctx, OpeningHours hours) {
    final weather = ctx.weather;
    final condition = weather.condition;
    final filters = ctx.filters;
    final daylight = ctx.daylight;
    final isMarket = c.category == christmasMarket;
    final company = filters.company;

    // ---------- Scoring ----------
    var score = 0.0;
    final reasons = <WhyReason>[];
    void add(double points, [WhyReason? reason]) {
      score += points;
      if (reason != null && !reasons.contains(reason)) reasons.add(reason);
    }

    if (isMarket && ctx.christmasSeason && condition.isDry && weather.isCold) {
      add(5, WhyReason.coldDryMarket);
    } else if (isMarket && ctx.christmasSeason && condition.isDry) {
      add(2.5);
    }
    if (isMarket && daylight != DaylightPhase.day) {
      add(1.5, WhyReason.lightsAfterDark);
    }
    if (c.indoor && condition.isWet) add(3, WhyReason.rainyIndoor);
    if (c.indoor && condition.isSnow) add(3, WhyReason.snowyIndoor);

    if (!c.indoor && condition.isDry) {
      if (weather.isHot && waterCategories.contains(c.category)) {
        add(2, WhyReason.coolOff);
      }
      if (condition.isSunny && weather.isWarm) {
        add(3, WhyReason.sunnyOutdoor);
      } else if (!weather.isCold && !isMarket) {
        add(1.5, WhyReason.pleasantOutdoor);
      } else if (weather.temperatureC < 0 && !isMarket) {
        add(-1.5);
      }
    }
    if (c.indoor && condition.isDry && weather.isCold) {
      add(1.5, WhyReason.cosyIndoor);
    }

    // Getting dark: short outdoor things still fit, long ones do not.
    if (!c.indoor && !c.goodAfterDark && daylight == DaylightPhase.darkSoon) {
      if (c.durationMinutes <= ctx.minutesUntilSunset) {
        add(0.5, WhyReason.beforeDark);
      } else {
        add(-3);
      }
    }

    // Opens later today: still fine, slightly less attractive.
    final untilOpen = hours.minutesUntilOpen(ctx.now);
    if (untilOpen > 0) add(untilOpen > 180 ? -1.5 : -0.5);

    if (c.isEvent) add(1, WhyReason.happeningToday);
    if (c.free) add(0.5, WhyReason.freeFun);
    if (company != null && c.suitableFor.contains(company)) {
      add(0.5, WhyReason.goodForCompany);
    }
    final budget = filters.time.minutes;
    if (c.durationMinutes >= budget * 0.4 && c.durationMinutes <= budget * 1.2) {
      add(1, WhyReason.fitsTime);
    }

    score += _dailyJitter(c.id, ctx.now);
    if (reasons.isEmpty) reasons.add(WhyReason.fitsTime);

    return Suggestion(
      id: c.id,
      kind: c.isEvent ? SuggestionKind.event : SuggestionKind.place,
      title: c.title,
      description: c.description,
      category: c.category,
      durationMinutes: c.durationMinutes,
      free: c.free,
      indoor: c.indoor,
      reasons: List.unmodifiable(reasons),
      score: score,
      area: c.area,
      phraseHint: c.phraseHint,
      muenchenDeUrl: c.muenchenDeUrl,
      lat: c.lat,
      lon: c.lon,
      opensAt: untilOpen > 0 ? hours.opensAt : null,
      closesAt: hours.closesAt,
      verified: c.verified,
      startMonth: c.startMonth,
      // Photo-less cards get a general Munich view in suggest().
      photo: c.photo,
    );
  }

  /// Deterministic value in [0, 0.5) from id + date, so the order changes
  /// day by day but not on every rebuild.
  static double _dailyJitter(String id, DateTime now) {
    final key = '$id-${now.year}-${now.month}-${now.day}';
    var hash = 0x811c9dc5;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return (hash % 1000) / 2000;
  }
}

/// Common view of a place or an event for the rules.
class _Candidate {
  const _Candidate({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.area,
    required this.indoor,
    required this.free,
    required this.durationMinutes,
    required this.suitableFor,
    required this.seasons,
    required this.goodAfterDark,
    required this.hours,
    required this.phraseHint,
    required this.muenchenDeUrl,
    required this.lat,
    required this.lon,
    required this.isEvent,
    required this.verified,
    required this.startMonth,
    this.photo = PlacePhoto.none,
  });

  factory _Candidate.fromPlace(Place p) => _Candidate(
        id: p.id,
        title: p.name,
        description: p.description,
        category: p.category,
        area: p.area,
        indoor: p.indoor,
        free: p.free,
        durationMinutes: p.durationMinutes,
        suitableFor: p.suitableFor,
        seasons: p.seasons,
        goodAfterDark: p.goodAfterDark,
        hours: p.hours,
        phraseHint: p.phraseHint,
        muenchenDeUrl: p.muenchenDeUrl,
        lat: p.lat,
        lon: p.lon,
        isEvent: false,
        verified: true,
        startMonth: null,
        photo: p.photo,
      );

  factory _Candidate.fromEvent(CityEvent e) => _Candidate(
        id: e.id,
        title: e.name,
        description: e.description,
        category: e.category,
        area: e.area,
        indoor: e.indoor,
        free: e.free,
        durationMinutes: e.durationMinutes,
        suitableFor: e.suitableFor,
        seasons: const {},
        // Events with evening hours (markets, festivals) are lit up.
        goodAfterDark: true,
        hours: e.hours,
        phraseHint: e.phraseHint,
        muenchenDeUrl: e.muenchenDeUrl,
        lat: e.lat,
        lon: e.lon,
        isEvent: true,
        verified: e.verified,
        startMonth: e.startDate.month,
        photo: e.photo,
      );

  final String id;
  final LocalizedText title;
  final LocalizedText description;
  final String category;
  final String area;
  final bool indoor;
  final bool free;
  final int durationMinutes;
  final Set<Company> suitableFor;
  final Set<Season> seasons;
  final bool goodAfterDark;
  final OpeningHours hours;
  final PhraseHint? phraseHint;
  final String muenchenDeUrl;
  final double? lat;
  final double? lon;
  final bool isEvent;
  final bool verified;
  final int? startMonth;
  final PlacePhoto photo;
}

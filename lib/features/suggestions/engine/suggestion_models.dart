import '../../../core/sun.dart';
import '../../../data/models/common.dart';
import '../../../data/models/place.dart';
import '../../../data/models/weather.dart';

/// How much time the user has.
enum TimeBudget {
  short(30),
  medium(120),
  day(480);

  const TimeBudget(this.minutes);

  final int minutes;

  /// Longest activity that still fits this budget.
  int get maxDurationMinutes => switch (this) {
        TimeBudget.short => 45,
        TimeBudget.medium => 180,
        TimeBudget.day => 24 * 60,
      };
}

class SuggestionFilters {
  const SuggestionFilters({
    this.time = TimeBudget.medium,
    this.company,
    this.freeOnly = false,
  });

  final TimeBudget time;

  /// `null` = anyone / no preference.
  final Company? company;
  final bool freeOnly;

  SuggestionFilters copyWith({
    TimeBudget? time,
    Company? Function()? company,
    bool? freeOnly,
  }) =>
      SuggestionFilters(
        time: time ?? this.time,
        company: company == null ? this.company : company(),
        freeOnly: freeOnly ?? this.freeOnly,
      );

  @override
  bool operator ==(Object other) =>
      other is SuggestionFilters &&
      other.time == time &&
      other.company == company &&
      other.freeOnly == freeOnly;

  @override
  int get hashCode => Object.hash(time, company, freeOnly);
}

/// Everything the engine needs to know about "right now".
class SuggestionContext {
  SuggestionContext({
    required this.now,
    required this.weather,
    required this.filters,
    SunTimes? sun,
  }) : sun = sun ?? sunTimesForMunich(now);

  final DateTime now;
  final Weather weather;
  final SuggestionFilters filters;
  final SunTimes sun;

  DaylightPhase get daylight => daylightPhaseAt(now, sun);

  Season get season => Season.ofDate(now);

  bool get christmasSeason => isChristmasSeason(now);

  int get minutesUntilSunset => sun.sunset.difference(now).inMinutes;
}

/// Why a card is shown right now. The UI turns these into friendly text.
/// Listed roughly from most to least specific.
enum WhyReason {
  coldDryMarket,
  lightsAfterDark,
  rainyIndoor,
  snowyIndoor,
  coolOff,
  sunnyOutdoor,
  cosyIndoor,
  pleasantOutdoor,
  beforeDark,
  happeningToday,
  freeFun,
  goodForCompany,
  fitsTime,
}

enum SuggestionKind { place, event }

/// One card in the swipe stack.
class Suggestion {
  const Suggestion({
    required this.id,
    required this.kind,
    required this.title,
    required this.description,
    required this.category,
    required this.durationMinutes,
    required this.free,
    required this.indoor,
    required this.reasons,
    required this.score,
    this.area = '',
    this.phraseHint,
    this.muenchenDeUrl = '',
    this.lat,
    this.lon,
    this.opensAt,
    this.closesAt,
    this.verified = true,
    this.startMonth,
    this.photo = PlacePhoto.none,
  });

  final String id;
  final SuggestionKind kind;
  final LocalizedText title;
  final LocalizedText description;
  final String category;
  final int durationMinutes;
  final bool free;
  final bool indoor;

  /// Most important reason first. Never empty.
  final List<WhyReason> reasons;
  final double score;
  final String area;
  final PhraseHint? phraseHint;
  final String muenchenDeUrl;
  final double? lat;
  final double? lon;

  /// Set when the place/event opens later today.
  final ClockTime? opensAt;
  final ClockTime? closesAt;

  /// `false` for events whose dates have not been checked by a human yet.
  final bool verified;

  /// Month the event usually starts (events only). Used for vague wording
  /// like "usually in Advent" when the dates are not verified.
  final int? startMonth;

  /// Bundled photo: the item's own, or a general Munich view.
  final PlacePhoto photo;

  WhyReason get mainReason => reasons.first;

  /// The same suggestion with another photo (fallback assignment).
  Suggestion withPhoto(PlacePhoto photo) => Suggestion(
        id: id,
        kind: kind,
        title: title,
        description: description,
        category: category,
        durationMinutes: durationMinutes,
        free: free,
        indoor: indoor,
        reasons: reasons,
        score: score,
        area: area,
        phraseHint: phraseHint,
        muenchenDeUrl: muenchenDeUrl,
        lat: lat,
        lon: lon,
        opensAt: opensAt,
        closesAt: closesAt,
        verified: verified,
        startMonth: startMonth,
        photo: photo,
      );
}

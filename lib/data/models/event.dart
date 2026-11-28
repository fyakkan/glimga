import '../../core/json.dart';
import 'common.dart';
import 'place.dart';

/// A dated happening such as a Christmas market or a summer festival.
class CityEvent {
  const CityEvent({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.startDate,
    required this.endDate,
    this.area = '',
    this.lat,
    this.lon,
    this.indoor = false,
    this.free = true,
    this.durationMinutes = 90,
    this.suitableFor = const {},
    this.hours = const OpeningHours(),
    this.phraseHint,
    this.muenchenDeUrl = '',
    this.verified = false,
    this.photo = PlacePhoto.none,
  });

  /// Returns `null` when id, name or a valid date range is missing.
  static CityEvent? fromJson(JsonMap json) {
    final id = readString(json, 'id');
    final name = LocalizedText.fromJson(json['name']);
    final start = _parseDate(readStringOrNull(json, 'start_date'));
    final end = _parseDate(readStringOrNull(json, 'end_date'));
    if (id.isEmpty || name.isEmpty || start == null || end == null) return null;
    if (end.isBefore(start)) return null;
    final duration = readInt(json, 'duration_minutes', fallback: 90);
    return CityEvent(
      id: id,
      name: name,
      description: LocalizedText.fromJson(json['description']),
      category: readString(json, 'category', fallback: 'festival'),
      startDate: start,
      endDate: end,
      area: readString(json, 'area'),
      lat: readLatitude(json, 'lat'),
      lon: readLongitude(json, 'lon'),
      indoor: readBool(json, 'indoor'),
      free: readBool(json, 'free', fallback: true),
      durationMinutes: duration > 0 ? duration : 90,
      suitableFor: readCompanies(json, 'suitable_for'),
      hours: OpeningHours.fromJson(json),
      phraseHint: PhraseHint.fromJson(json['phrase_hint']),
      muenchenDeUrl: readMuenchenDeUrl(json, 'muenchen_de_url'),
      verified: readBool(json, 'verified'),
      photo: PlacePhoto.fromJson(json['photo']),
    );
  }

  final String id;
  final LocalizedText name;
  final LocalizedText description;
  final String category;

  /// Inclusive date range (time part is midnight).
  final DateTime startDate;
  final DateTime endDate;
  final String area;
  final double? lat;
  final double? lon;
  final bool indoor;
  final bool free;
  final int durationMinutes;
  final Set<Company> suitableFor;
  final OpeningHours hours;
  final PhraseHint? phraseHint;
  final String muenchenDeUrl;

  /// `false` until a human has checked the real dates and hours.
  final bool verified;

  /// Bundled photo with attribution ([PlacePhoto.none] when none was found).
  final PlacePhoto photo;

  /// True if the event runs on the calendar day of [now] and is not closed
  /// that weekday. Opening hours are checked by the suggestion engine.
  bool runsOn(DateTime now) {
    final day = DateTime(now.year, now.month, now.day);
    if (day.isBefore(startDate) || day.isAfter(endDate)) return false;
    return !hours.isClosedOn(day);
  }

  static DateTime? _parseDate(String? value) {
    if (value == null) return null;
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(value);
    if (match == null) return null;
    final y = int.tryParse(match.group(1) ?? '');
    final m = int.tryParse(match.group(2) ?? '');
    final d = int.tryParse(match.group(3) ?? '');
    if (y == null || m == null || d == null) return null;
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    final date = DateTime(y, m, d);
    // Reject overflowed dates such as 2026-02-31.
    if (date.month != m || date.day != d) return null;
    return date;
  }
}

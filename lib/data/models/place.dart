import '../../core/json.dart';
import 'common.dart';

/// A curated Munich place that can become a suggestion card.
class Place {
  const Place({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.area = '',
    this.lat,
    this.lon,
    this.indoor = false,
    this.free = false,
    this.durationMinutes = 60,
    this.suitableFor = const {},
    this.seasons = const {},
    this.goodAfterDark = false,
    this.hours = const OpeningHours(),
    this.phraseHint,
    this.muenchenDeUrl = '',
  });

  /// Returns `null` (item is skipped) when id or name is missing.
  static Place? fromJson(JsonMap json) {
    final id = readString(json, 'id');
    final name = LocalizedText.fromJson(json['name']);
    if (id.isEmpty || name.isEmpty) return null;
    final duration = readInt(json, 'duration_minutes', fallback: 60);
    return Place(
      id: id,
      name: name,
      description: LocalizedText.fromJson(json['description']),
      category: readString(json, 'category', fallback: 'sight'),
      area: readString(json, 'area'),
      lat: readLatitude(json, 'lat'),
      lon: readLongitude(json, 'lon'),
      indoor: readBool(json, 'indoor'),
      free: readBool(json, 'free'),
      durationMinutes: duration > 0 ? duration : 60,
      suitableFor: readCompanies(json, 'suitable_for'),
      seasons: readSeasons(json, 'seasons'),
      goodAfterDark: readBool(json, 'good_after_dark'),
      hours: OpeningHours.fromJson(json),
      phraseHint: PhraseHint.fromJson(json['phrase_hint']),
      muenchenDeUrl: readMuenchenDeUrl(json, 'muenchen_de_url'),
    );
  }

  final String id;
  final LocalizedText name;
  final LocalizedText description;
  final String category;
  final String area;
  final double? lat;
  final double? lon;
  final bool indoor;
  final bool free;
  final int durationMinutes;

  /// Empty means suitable for everyone.
  final Set<Company> suitableFor;

  /// Empty means all year.
  final Set<Season> seasons;

  /// Outdoor places are hidden after dark unless this is true.
  final bool goodAfterDark;
  final OpeningHours hours;
  final PhraseHint? phraseHint;
  final String muenchenDeUrl;
}

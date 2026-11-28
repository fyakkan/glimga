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
    this.photo = PlacePhoto.none,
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
      photo: PlacePhoto.fromJson(json['photo']),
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
  final PlacePhoto photo;
}

/// A free Wikimedia Commons photo, bundled by tools/place_photos as
/// `assets/images/places/{id}.jpg` (never loaded from the network). Only shown
/// with its attribution; empty when anything is off.
class PlacePhoto {
  const PlacePhoto({this.imageAsset = '', this.author = '', this.licence = '', this.sourceUrl = ''});

  static const none = PlacePhoto();

  static final _assetPattern = RegExp(r'^assets/images/(places|events|fallback)/[a-z0-9-]+\.jpg$');

  /// Accepts only a bundled asset path and a Commons source page; a photo
  /// without author or licence is dropped (attribution is required).
  static PlacePhoto fromJson(Object? raw) {
    final json = asJsonMap(raw);
    if (json == null) return none;
    final asset = readString(json, 'image_asset');
    final source = readString(json, 'source_url');
    final author = readString(json, 'author');
    final licence = readString(json, 'licence');
    final sourceUri = Uri.tryParse(source);
    final okAsset = _assetPattern.hasMatch(asset);
    final okSource = sourceUri != null && sourceUri.scheme == 'https' && sourceUri.host == 'commons.wikimedia.org';
    if (!okAsset || !okSource || author.isEmpty || licence.isEmpty) return none;
    return PlacePhoto(imageAsset: asset, author: author, licence: licence, sourceUrl: source);
  }

  /// Bundled asset path, e.g. assets/images/places/monopteros.jpg.
  final String imageAsset;
  final String author;
  final String licence;
  final String sourceUrl;

  bool get isEmpty => imageAsset.isEmpty;
}

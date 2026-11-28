import '../../core/json.dart';
import 'common.dart';

/// A tiny daily mission, e.g. "Say Servus to your bus driver".
class Mission {
  const Mission({required this.id, required this.text, this.outdoor = false, this.seasons = const {}});

  static Mission? fromJson(JsonMap json) {
    final id = readString(json, 'id');
    final text = LocalizedText.fromJson(json['text']);
    if (id.isEmpty || text.isEmpty) return null;
    return Mission(
      id: id,
      text: text,
      outdoor: readBool(json, 'outdoor'),
      seasons: readSeasons(json, 'seasons'),
    );
  }

  final String id;
  final LocalizedText text;

  /// Needs dry weather (skipped on rain/snow days when possible).
  final bool outdoor;

  /// Empty means all year.
  final Set<Season> seasons;
}

/// One square on the Munich Bingo card.
class BingoItem {
  const BingoItem({
    required this.id,
    required this.text,
    this.seasons = const {},
  });

  static BingoItem? fromJson(JsonMap json) {
    final id = readString(json, 'id');
    final text = LocalizedText.fromJson(json['text']);
    if (id.isEmpty || text.isEmpty) return null;
    return BingoItem(
      id: id,
      text: text,
      seasons: readSeasons(json, 'seasons'),
    );
  }

  final String id;
  final LocalizedText text;

  /// Empty means all year.
  final Set<Season> seasons;
}

/// A Bavarian phrase for non-locals.
class Phrase {
  const Phrase({
    required this.id,
    required this.phrase,
    required this.meaning,
    this.example = const LocalizedText(),
  });

  static Phrase? fromJson(JsonMap json) {
    final id = readString(json, 'id');
    final phrase = readString(json, 'phrase');
    final meaning = LocalizedText.fromJson(json['meaning']);
    if (id.isEmpty || phrase.isEmpty || meaning.isEmpty) return null;
    return Phrase(
      id: id,
      phrase: phrase,
      meaning: meaning,
      example: LocalizedText.fromJson(json['example']),
    );
  }

  final String id;
  final String phrase;
  final LocalizedText meaning;
  final LocalizedText example;

  PhraseHint get asHint => PhraseHint(phrase: phrase, meaning: meaning);
}

/// One stop of a Glimmer Walk. Coordinates normally come from places.json
/// via [placeId]; [lat]/[lon] are only a fallback for stops without a place.
class WalkStop {
  const WalkStop({
    required this.name,
    this.placeId = '',
    this.lat,
    this.lon,
    this.kind = 'sight',
    this.note = const LocalizedText(),
    this.mapsName = '',
  });

  /// A stop needs a place id or valid coordinates.
  static WalkStop? fromJson(JsonMap json) {
    final name = LocalizedText.fromJson(json['name']);
    final placeId = readString(json, 'place_id');
    final lat = readLatitude(json, 'lat');
    final lon = readLongitude(json, 'lon');
    final hasCoords = lat != null && lon != null;
    if (name.isEmpty || (placeId.isEmpty && !hasCoords)) return null;
    return WalkStop(
      name: name,
      placeId: placeId,
      lat: hasCoords ? lat : null,
      lon: hasCoords ? lon : null,
      kind: readString(json, 'kind', fallback: 'sight'),
      note: LocalizedText.fromJson(json['note']),
      mapsName: readString(json, 'maps_name').trim(),
    );
  }

  final LocalizedText name;
  final String placeId;

  /// Name Google Maps should search for ("Asamkirche" -> "Asamkirche,
  /// München"), checked by a human; empty = use the coordinates.
  final String mapsName;
  final double? lat;
  final double? lon;
  final String kind;
  final LocalizedText note;
}

/// A walk: 3-8 stops in order, plus the real walking path pre-computed at
/// build time (tools/walk_routes/build_routes.py, OSRM on OpenStreetMap).
class GlimmerWalk {
  const GlimmerWalk({
    required this.id,
    required this.title,
    required this.stops,
    this.intro = const LocalizedText(),
    this.durationMinutes = 45,
    this.area = '',
    this.type = 'city',
    this.rainOk = false,
    this.loop = false,
    this.path = '',
    this.distanceMeters = 0,
    this.legDistancesMeters = const [],
  });

  /// A walk needs at least two valid stops; bad stops are skipped.
  static GlimmerWalk? fromJson(JsonMap json) {
    final id = readString(json, 'id');
    final title = LocalizedText.fromJson(json['title']);
    final stops = parseItems(json['stops'], WalkStop.fromJson, label: 'walk $id stops');
    if (id.isEmpty || title.isEmpty || stops.length < 2) return null;
    final duration = readInt(json, 'duration_minutes', fallback: 45);
    final rawLegs = json['leg_distances_m'];
    return GlimmerWalk(
      id: id,
      title: title,
      stops: stops,
      intro: LocalizedText.fromJson(json['intro']),
      durationMinutes: duration > 0 ? duration : 45,
      area: readString(json, 'area'),
      type: readString(json, 'type', fallback: 'city'),
      rainOk: readBool(json, 'rain_ok'),
      loop: readBool(json, 'loop'),
      path: readString(json, 'path'),
      distanceMeters: readInt(json, 'distance_m'),
      legDistancesMeters: [
        if (rawLegs is List)
          for (final leg in rawLegs)
            if (leg is num && leg >= 0) leg.round(),
      ],
    );
  }

  final String id;
  final LocalizedText title;

  /// One line: why this walk is beautiful.
  final LocalizedText intro;
  final List<WalkStop> stops;
  final int durationMinutes;
  final String area;

  /// nature / river / view / city.
  final String type;

  /// Fine in the rain (short, in town).
  final bool rainOk;

  /// Ends where it starts (the path goes back to the first stop).
  final bool loop;

  /// Encoded polyline (precision 5) of the real walking path; empty = draw
  /// straight lines between the stops.
  final String path;
  final int distanceMeters;

  /// Walking distance from each stop to the next (length = stops - 1, or
  /// stops for a loop).
  final List<int> legDistancesMeters;
}

/// A positive Munich news item, written in our own words by the offline
/// pipeline. Only a short summary is ever shown, never the article text.
class GoodNewsItem {
  const GoodNewsItem({
    required this.id,
    required this.headline,
    this.summary = const LocalizedText(),
    this.source = '',
    this.url = '',
    this.date,
    this.sample = false,
  });

  static GoodNewsItem? fromJson(JsonMap json) {
    final id = readString(json, 'id');
    final headline = LocalizedText.fromJson(json['headline']);
    if (id.isEmpty || headline.isEmpty) return null;
    final rawUrl = readString(json, 'url');
    final uri = Uri.tryParse(rawUrl);
    return GoodNewsItem(
      id: id,
      headline: headline,
      summary: LocalizedText.fromJson(json['summary']),
      source: readString(json, 'source'),
      url: (uri != null && uri.scheme == 'https') ? rawUrl : '',
      date: DateTime.tryParse(readString(json, 'date')),
      sample: readBool(json, 'sample'),
    );
  }

  final String id;
  final LocalizedText headline;
  final LocalizedText summary;
  final String source;
  final String url;
  final DateTime? date;

  /// True for placeholder items shipped before the pipeline ran.
  final bool sample;
}

/// "Munich secret of the day": a little-known fact or hidden spot, checked
/// against [sourceUrl] and written in our own words.
class MunichSecret {
  const MunichSecret({
    required this.id,
    required this.title,
    required this.story,
    required this.place,
    required this.mapsName,
    required this.sourceUrl,
  });

  /// Skipped (null) without id, title, story, a place or an https source:
  /// an unverifiable secret is never shown.
  static MunichSecret? fromJson(JsonMap json) {
    final id = readString(json, 'id');
    final title = LocalizedText.fromJson(json['title']);
    final story = LocalizedText.fromJson(json['story']);
    final place = LocalizedText.fromJson(json['place']);
    final source = readString(json, 'source_url');
    final uri = Uri.tryParse(source);
    if (id.isEmpty || title.isEmpty || story.isEmpty || place.isEmpty) return null;
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    final mapsName = readString(json, 'maps_name').trim();
    return MunichSecret(
      id: id,
      title: title,
      story: story,
      place: place,
      mapsName: mapsName.isEmpty ? place.de : mapsName,
      sourceUrl: source,
    );
  }

  final String id;
  final LocalizedText title;
  final LocalizedText story;

  /// Shown under the story ("Frauenkirche").
  final LocalizedText place;

  /// Searched in Google Maps as "[mapsName], München".
  final String mapsName;
  final String sourceUrl;
}

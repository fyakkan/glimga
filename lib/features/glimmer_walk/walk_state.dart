import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/log.dart';
import '../../data/content_repository.dart';
import '../../data/models/content_items.dart';
import '../../data/models/place.dart';
import '../../data/models/weather.dart';
import '../../data/providers.dart';
import '../suggestions/suggestions_controller.dart';

/// Munich city limits (generous bounding box). Anything outside is a data
/// error, never shown.
abstract final class MunichBounds {
  static const south = 48.06;
  static const north = 48.25;
  static const west = 11.36;
  static const east = 11.73;

  static bool contains(double lat, double lon) => lat >= south && lat <= north && lon >= west && lon <= east;
}

class ResolvedStop {
  const ResolvedStop({required this.stop, required this.point, this.walkMinutesFromPrevious = 0});

  final WalkStop stop;
  final LatLng point;

  /// Approximate walking time from the previous stop (0 for the first).
  final int walkMinutesFromPrevious;
}

class ResolvedWalk {
  const ResolvedWalk({required this.walk, required this.stops, this.path = const []});

  final GlimmerWalk walk;
  final List<ResolvedStop> stops;

  /// The real walking path (bundled, works offline); empty = none was
  /// built, the map then joins the stops with straight lines.
  final List<LatLng> path;

  /// What the map draws.
  List<LatLng> get line => path.length >= 2 ? path : [for (final s in stops) s.point];
}

/// Decodes a Google/OSRM encoded polyline (precision 5). Returns an empty
/// list (never throws) on malformed input, or (with [munichOnly]) when a
/// point lies outside Munich.
List<LatLng> decodePolyline(String encoded, {bool munichOnly = true}) {
  final points = <LatLng>[];
  var index = 0;
  var lat = 0;
  var lon = 0;
  try {
    while (index < encoded.length) {
      final deltas = <int>[];
      for (var coord = 0; coord < 2; coord++) {
        var shift = 0;
        var result = 0;
        int b;
        do {
          if (index >= encoded.length) return const [];
          b = encoded.codeUnitAt(index++) - 63;
          result |= (b & 0x1f) << shift;
          shift += 5;
        } while (b >= 0x20);
        deltas.add((result & 1) != 0 ? ~(result >> 1) : result >> 1);
      }
      lat += deltas[0];
      lon += deltas[1];
      final la = lat / 1e5;
      final lo = lon / 1e5;
      if (munichOnly && !MunichBounds.contains(la, lo)) return const [];
      points.add(LatLng(la, lo));
    }
  } on Object {
    return const [];
  }
  return points;
}

/// Straight-line distance in metres.
double distanceMeters(LatLng a, LatLng b) => const Distance().as(LengthUnit.Meter, a, b);

/// Walking minutes for a straight line: streets add ~30 %, 4.5 km/h.
/// Rounded up to whole minutes, at least 1.
int walkingMinutes(double meters) => math.max(1, (meters * 1.3 / 75).ceil());

/// Takes each stop's coordinates from places.json (via place_id). Returns
/// null – and the walk is not shown – if any stop has no known place or
/// lies outside Munich. Coordinates are never guessed.
ResolvedWalk? resolveWalk(GlimmerWalk walk, Map<String, Place> placesById) {
  final out = <ResolvedStop>[];
  for (final stop in walk.stops) {
    double? lat;
    double? lon;
    if (stop.placeId.isNotEmpty) {
      final place = placesById[stop.placeId];
      if (place == null) {
        logWarn('walk ${walk.id}: unknown place ${stop.placeId}, walk dropped');
        return null;
      }
      lat = place.lat;
      lon = place.lon;
    } else {
      lat = stop.lat;
      lon = stop.lon;
    }
    if (lat == null || lon == null || !MunichBounds.contains(lat, lon)) {
      logWarn('walk ${walk.id}: stop without valid Munich coordinates, walk dropped');
      return null;
    }
    final point = LatLng(lat, lon);
    final prev = out.isEmpty ? null : out.last.point;
    final legs = walk.legDistancesMeters;
    final i = out.length;
    // Real walking distance of the leg when the route was built, else the
    // straight line plus ~30 %.
    final minutes = prev == null
        ? 0
        : (i - 1 < legs.length && legs[i - 1] > 0
            ? math.max(1, (legs[i - 1] / 75).ceil())
            : walkingMinutes(distanceMeters(prev, point)));
    out.add(ResolvedStop(stop: stop, point: point, walkMinutesFromPrevious: minutes));
  }
  if (out.length < 2) return null;
  return ResolvedWalk(walk: walk, stops: List.unmodifiable(out), path: decodePolyline(walk.path));
}

List<ResolvedWalk> resolveWalks(ContentBundle content, {bool routes = false}) {
  final byId = {for (final p in content.places) p.id: p};
  final source = routes ? content.routes : content.walks;
  return source.map((w) => resolveWalk(w, byId)).whereType<ResolvedWalk>().toList(growable: false);
}

/// Walk mode A: destinations with a resolvable route, in file order.
final routesProvider = Provider<AsyncValue<List<ResolvedWalk>>>(
  (ref) => ref.watch(contentProvider).whenData((c) => resolveWalks(c, routes: true)),
);

/// "Surprise me" order for a date: the walk of the day first, then the
/// others (for "Show another"). The same for everyone on a date. On rain or
/// snow the rain-friendly walks come first, shortest first.
List<ResolvedWalk> walkOrder(List<ResolvedWalk> walks, DateTime date, {Weather? weather}) {
  if (walks.isEmpty) return const [];
  final sorted = [...walks]..sort((a, b) => a.walk.id.compareTo(b.walk.id));
  final dry = weather?.condition.isDry ?? true;
  if (!dry) {
    int rank(ResolvedWalk w) => w.walk.rainOk ? 0 : 1;
    sorted.sort((a, b) {
      final byRain = rank(a).compareTo(rank(b));
      if (byRain != 0) return byRain;
      final byDuration = a.walk.durationMinutes.compareTo(b.walk.durationMinutes);
      return byDuration != 0 ? byDuration : a.walk.id.compareTo(b.walk.id);
    });
    return sorted;
  }
  final seed = date.year * 10000 + date.month * 100 + date.day;
  final first = math.Random(seed).nextInt(sorted.length);
  return [...sorted.sublist(first), ...sorted.sublist(0, first)];
}

/// Walk of the day (first of [walkOrder]).
ResolvedWalk? pickWalk(List<ResolvedWalk> walks, DateTime date, {Weather? weather}) {
  final order = walkOrder(walks, date, weather: weather);
  return order.isEmpty ? null : order.first;
}

/// How often "Show another" was tapped (this session).
class WalkShuffle extends Notifier<int> {
  @override
  int build() => 0;

  void next() => state++;
}

final walkShuffleProvider = NotifierProvider<WalkShuffle, int>(WalkShuffle.new);

final walkOfTheDayProvider = Provider<AsyncValue<ResolvedWalk?>>((ref) {
  final now = ref.watch(effectiveNowProvider);
  final weather = ref.watch(effectiveWeatherProvider);
  final shuffle = ref.watch(walkShuffleProvider);
  return ref.watch(contentProvider).whenData((c) {
    final order = walkOrder(resolveWalks(c), now, weather: weather);
    return order.isEmpty ? null : order[shuffle % order.length];
  });
});

/// Links that open the stop in a real maps app for navigation.
/// Android: geo: (any maps app), iOS: Apple Maps, fallback: Google Maps web.
List<Uri> mapsUris(LatLng p, String label, {required TargetPlatform platform}) {
  final ll = '${p.latitude.toStringAsFixed(5)},${p.longitude.toStringAsFixed(5)}';
  final google = Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': ll});
  return switch (platform) {
    TargetPlatform.android => [
        Uri(scheme: 'geo', path: ll, queryParameters: {'q': '$ll($label)'}),
        google,
      ],
    TargetPlatform.iOS => [
        Uri.https('maps.apple.com', '/', {'ll': ll, 'q': label}),
        google,
      ],
    _ => [google],
  };
}

String _ll(LatLng p) => '${p.latitude.toStringAsFixed(5)},${p.longitude.toStringAsFixed(5)}';

/// One Google Maps walking route through ALL [stops] in order (Google Maps
/// URLs format, no key). No origin, so Maps starts at the user's location;
/// the last stop is the destination, the others are waypoints separated by
/// an encoded "|" (%7C). Opens the Google Maps app if installed, otherwise
/// the browser – on iOS too (Apple Maps URLs cannot do several stops).
Uri googleMapsWalkingRoute(List<LatLng> stops, {List<String> names = const []}) {
  if (stops.isEmpty) return googleMapsWalkingTo(null);
  String at(int i) => _mapsPlace(stops[i], i < names.length ? names[i] : '');
  final destination = at(stops.length - 1);
  final waypoints = [for (var i = 0; i < stops.length - 1; i++) at(i)].join('%7C');
  final buffer = StringBuffer('https://www.google.com/maps/dir/?api=1&travelmode=walking&destination=$destination');
  if (waypoints.isNotEmpty) buffer.write('&waypoints=$waypoints');
  return Uri.parse(buffer.toString());
}

/// Walking directions from the user's location to one stop.
Uri googleMapsWalkingTo(LatLng? stop, {String name = ''}) => Uri.parse(
      'https://www.google.com/maps/dir/?api=1&travelmode=walking'
      '${stop == null ? '' : '&destination=${_mapsPlace(stop, name)}'}',
    );

/// "Asamkirche, München" (so Maps shows the place's real name instead of a
/// nearby shop), or the coordinates when no checked name exists.
String _mapsPlace(LatLng point, String name) =>
    name.isEmpty ? _ll(point) : Uri.encodeQueryComponent('$name, München');

/// Map tile source; null = flutter_map's default network provider (OSM).
/// Overridden in tests to simulate being offline.
final walkTileProviderProvider = Provider<TileProvider?>((ref) => null);

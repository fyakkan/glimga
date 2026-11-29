import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../core/json.dart';
import '../../core/log.dart';
import '../../data/models/common.dart';
import '../../data/providers.dart';
import '../suggestions/suggestions_controller.dart';
import 'walk_state.dart';

/// Marienplatz: map centre when the location is unknown, and the demo
/// start point ("Pretend I'm at Marienplatz").
const munichCentre = LatLng(48.13739, 11.57497);

// ---------------------------------------------------------------------------
// Data: scenic waypoint pool + popular destinations (assets/data)
// ---------------------------------------------------------------------------

class ScenicPoint {
  const ScenicPoint({required this.id, required this.name, required this.via, required this.type, required this.point});

  static ScenicPoint? fromJson(JsonMap json) {
    final id = readString(json, 'id');
    final name = LocalizedText.fromJson(json['name']);
    final lat = readLatitude(json, 'lat');
    final lon = readLongitude(json, 'lon');
    if (id.isEmpty || name.isEmpty || lat == null || lon == null || !MunichBounds.contains(lat, lon)) return null;
    final via = LocalizedText.fromJson(json['via']);
    return ScenicPoint(
      id: id,
      name: name,
      via: via.isEmpty ? name : via,
      type: readString(json, 'type', fallback: 'nature'),
      point: LatLng(lat, lon),
    );
  }

  final String id;
  final LocalizedText name;

  /// Short area name for "via ..." ("Englischer Garten", "Isar").
  final LocalizedText via;

  /// nature / river / view.
  final String type;
  final LatLng point;
}

/// A destination the user can pick from a list.
class Destination {
  const Destination({required this.id, required this.name, required this.point});

  final String id;
  final LocalizedText name;
  final LatLng point;
}

class ScenicData {
  const ScenicData({this.points = const [], this.popular = const []});

  final List<ScenicPoint> points;
  final List<Destination> popular;
}

final scenicDataProvider = FutureProvider<ScenicData>((ref) async {
  try {
    final raw = await ref.watch(assetBundleProvider).loadString('assets/data/scenic_points.json');
    final json = decodeJsonMap(raw) ?? const {};
    return ScenicData(
      points: parseItems(json['points'], ScenicPoint.fromJson, label: 'scenic points'),
      popular: parseItems(json['popular'], (m) {
        final id = readString(m, 'id');
        final name = LocalizedText.fromJson(m['name']);
        final lat = readLatitude(m, 'lat');
        final lon = readLongitude(m, 'lon');
        if (id.isEmpty || name.isEmpty || lat == null || lon == null) return null;
        return Destination(id: id, name: name, point: LatLng(lat, lon));
      }, label: 'popular destinations'),
    );
  } on Object catch (error) {
    logWarn('scenic points not loaded', error);
    return const ScenicData();
  }
});

// ---------------------------------------------------------------------------
// Choosing the scenic waypoints
// ---------------------------------------------------------------------------

/// Up to [max] scenic points that lie roughly between [start] and [end]:
/// the whole straight-line detour stays within [maxDetour] (30 %) of the
/// direct line. Nature and river points are preferred; points are visited
/// in the order they lie along the way. Empty when nothing fits.
List<ScenicPoint> pickScenicPoints(
  LatLng start,
  LatLng end,
  List<ScenicPoint> pool, {
  int max = 3,
  double maxDetour = 1.3,
}) {
  final direct = distanceMeters(start, end);
  if (direct < 400 || pool.isEmpty) return const [];
  final budget = direct * maxDetour;

  double along(ScenicPoint p) {
    // Position along S->D (0..1), for ordering the visit.
    final dx = end.longitude - start.longitude;
    final dy = end.latitude - start.latitude;
    final len = dx * dx + dy * dy;
    if (len == 0) return 0;
    return ((p.point.longitude - start.longitude) * dx + (p.point.latitude - start.latitude) * dy) / len;
  }

  double pathLength(List<ScenicPoint> points) {
    final ordered = [...points]..sort((a, b) => along(a).compareTo(along(b)));
    var total = 0.0;
    var prev = start;
    for (final p in ordered) {
      total += distanceMeters(prev, p.point);
      prev = p.point;
    }
    return total + distanceMeters(prev, end);
  }

  // Candidates inside the ellipse, not on top of start or destination.
  final candidates = [
    for (final p in pool)
      if (distanceMeters(start, p.point) > 150 &&
          distanceMeters(p.point, end) > 150 &&
          distanceMeters(start, p.point) + distanceMeters(p.point, end) <= budget)
        p,
  ];
  double weight(ScenicPoint p) => switch (p.type) {
        'nature' => 1.0,
        'river' => 1.0,
        _ => 0.8,
      };
  // Best first: green points that cost the least detour.
  candidates.sort((a, b) {
    final ca = (distanceMeters(start, a.point) + distanceMeters(a.point, end) - direct) / weight(a);
    final cb = (distanceMeters(start, b.point) + distanceMeters(b.point, end) - direct) / weight(b);
    final byCost = ca.compareTo(cb);
    return byCost != 0 ? byCost : a.id.compareTo(b.id);
  });

  final chosen = <ScenicPoint>[];
  for (final p in candidates) {
    if (chosen.length >= max) break;
    // Spread out: no two stops right next to each other.
    if (chosen.any((c) => distanceMeters(c.point, p.point) < 350)) continue;
    if (pathLength([...chosen, p]) <= budget) chosen.add(p);
  }
  chosen.sort((a, b) => along(a).compareTo(along(b)));
  return chosen;
}

// ---------------------------------------------------------------------------
// Routing (FOSSGIS OSRM, foot profile) with an in-memory cache
// ---------------------------------------------------------------------------

class RouteRequest {
  const RouteRequest({required this.start, required this.end, required this.endName});

  final LatLng start;
  final LatLng end;
  final String endName;

  String get _key =>
      '${start.latitude.toStringAsFixed(5)},${start.longitude.toStringAsFixed(5)}>'
      '${end.latitude.toStringAsFixed(5)},${end.longitude.toStringAsFixed(5)}';

  @override
  bool operator ==(Object other) => other is RouteRequest && other._key == _key;

  @override
  int get hashCode => _key.hashCode;
}

class ScenicRoute {
  const ScenicRoute({
    required this.request,
    required this.via,
    required this.path,
    required this.distanceMeters,
  });

  final RouteRequest request;

  /// The scenic stops in walking order (empty = direct route).
  final List<ScenicPoint> via;
  final List<LatLng> path;
  final double distanceMeters;

  /// Walking time at 4.5 km/h.
  int get minutes => math.max(1, (distanceMeters / 75).round());
}

const _osrmBase = 'https://routing.openstreetmap.de/routed-foot/route/v1/foot/';
const _userAgent = 'Glimga/1.0 (https://github.com/fyakkan/glimga; hackathon app, one request per route)';

/// One OSRM request through [points] in order. Throws on any failure.
Future<(List<LatLng>, double)> fetchFootRoute(http.Client client, List<LatLng> points) async {
  final coords = points.map((p) => '${p.longitude.toStringAsFixed(6)},${p.latitude.toStringAsFixed(6)}').join(';');
  final uri = Uri.parse('$_osrmBase$coords?overview=full&geometries=polyline');
  final response = await client.get(uri, headers: {'User-Agent': _userAgent}).timeout(const Duration(seconds: 12));
  if (response.statusCode != 200) throw StateError('routing HTTP ${response.statusCode}');
  final json = asJsonMap(jsonDecode(response.body)) ?? const {};
  final routes = json['routes'];
  final route = routes is List && routes.isNotEmpty ? asJsonMap(routes.first) : null;
  if (json['code'] != 'Ok' || route == null) throw StateError('routing: ${json['code']}');
  final path = decodePolyline(readString(route, 'geometry'), munichOnly: false);
  final distance = route['distance'];
  if (path.length < 2 || distance is! num) throw StateError('routing: empty route');
  return (path, distance.toDouble());
}

/// Last results by request (memory only): rebuilds and coming back never
/// ask the routing service twice for the same route.
final scenicRouteProvider = FutureProvider.family<ScenicRoute, RouteRequest>((ref, request) async {
  final data = await ref.watch(scenicDataProvider.future);
  final via = pickScenicPoints(request.start, request.end, data.points);
  final client = ref.watch(httpClientProvider);
  final (path, distance) = await fetchFootRoute(client, [request.start, for (final p in via) p.point, request.end]);
  return ScenicRoute(request: request, via: via, path: path, distanceMeters: distance);
});

// ---------------------------------------------------------------------------
// Where the user is
// ---------------------------------------------------------------------------

class UserLocation {
  const UserLocation({this.point, this.denied = false, this.demo = false});

  final LatLng? point;

  /// Permission denied or location off: ask for a start point instead.
  final bool denied;

  /// "Pretend I'm at Marienplatz" from the demo switch.
  final bool demo;
}

/// Overridable in tests (no platform channel there).
final positionFetcherProvider = Provider<Future<LatLng?> Function()>((ref) => _currentPosition);

Future<LatLng?> _currentPosition() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) return null;
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 10)),
    );
    return LatLng(pos.latitude, pos.longitude);
  } on Object catch (error) {
    logWarn('location unavailable', error);
    return null;
  }
}

final userLocationProvider = FutureProvider<UserLocation>((ref) async {
  if (ref.watch(demoProvider.select((d) => d.location)) == LocationPreset.marienplatz) {
    return const UserLocation(point: munichCentre, demo: true);
  }
  final point = await ref.watch(positionFetcherProvider)();
  return UserLocation(point: point, denied: point == null);
});

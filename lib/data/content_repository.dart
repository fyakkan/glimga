import 'package:flutter/services.dart';

import '../core/json.dart';
import '../core/log.dart';
import 'models/content_items.dart';
import 'models/event.dart';
import 'models/place.dart';

/// Everything the app reads from `assets/data/`.
class ContentBundle {
  const ContentBundle({
    this.places = const [],
    this.events = const [],
    this.missions = const [],
    this.bingoItems = const [],
    this.phrases = const [],
    this.walks = const [],
    this.routes = const [],
    this.goodNews = const [],
    this.secrets = const [],
  });

  final List<Place> places;
  final List<CityEvent> events;
  final List<Mission> missions;
  final List<BingoItem> bingoItems;
  final List<Phrase> phrases;
  final List<GlimmerWalk> walks;

  /// Walk mode A: one route per destination (last stop = destination).
  final List<GlimmerWalk> routes;
  final List<GoodNewsItem> goodNews;
  final List<MunichSecret> secrets;

  /// Finds a place or event title by suggestion id (for the saved list).
  Place? placeById(String id) {
    for (final p in places) {
      if (p.id == id) return p;
    }
    return null;
  }

  CityEvent? eventById(String id) {
    for (final e in events) {
      if (e.id == id) return e;
    }
    return null;
  }
}

abstract final class AssetPaths {
  static const places = 'assets/data/places.json';
  static const events = 'assets/data/events.json';
  static const missions = 'assets/data/missions.json';
  static const bingo = 'assets/data/bingo_items.json';
  static const phrases = 'assets/data/phrases.json';
  static const walks = 'assets/data/walks.json';
  static const routes = 'assets/data/routes.json';
  static const goodNews = 'assets/data/good_news.json';
  static const secrets = 'assets/data/secrets.json';
  static const demoWeather = 'assets/data/demo_weather.json';
}

/// Loads the bundled JSON. Each file is loaded independently: a missing or
/// broken file yields an empty list, never an exception.
class ContentRepository {
  const ContentRepository(this._bundle);

  final AssetBundle _bundle;

  Future<ContentBundle> loadAll() async {
    final (places, events, missions, bingo, phrases, walks, routes, news, secrets) = await (
      _load(AssetPaths.places, Place.fromJson),
      _load(AssetPaths.events, CityEvent.fromJson),
      _load(AssetPaths.missions, Mission.fromJson),
      _load(AssetPaths.bingo, BingoItem.fromJson),
      _load(AssetPaths.phrases, Phrase.fromJson),
      _load(AssetPaths.walks, GlimmerWalk.fromJson),
      _load(AssetPaths.routes, GlimmerWalk.fromJson),
      _load(AssetPaths.goodNews, GoodNewsItem.fromJson),
      _load(AssetPaths.secrets, MunichSecret.fromJson),
    ).wait;
    logInfo(
      'content: ${places.length} places, ${events.length} events, '
      '${missions.length} missions, ${bingo.length} bingo, '
      '${phrases.length} phrases, ${walks.length} walks, ${routes.length} routes, '
      '${news.length} news, ${secrets.length} secrets',
    );
    return ContentBundle(
      places: places,
      events: events,
      missions: missions,
      bingoItems: bingo,
      phrases: phrases,
      walks: walks,
      routes: routes,
      goodNews: news,
      secrets: secrets,
    );
  }

  Future<List<T>> _load<T>(String path, T? Function(JsonMap) parse) async {
    try {
      final source = await _bundle.loadString(path, cache: false);
      return decodeItems(source, parse, label: path);
    } on Object catch (error, stackTrace) {
      logWarn('could not load $path', error, stackTrace);
      return <T>[];
    }
  }
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/core/json.dart';
import 'package:glimga/data/models/content_items.dart';
import 'package:glimga/data/models/event.dart';
import 'package:glimga/data/models/place.dart';
import 'package:glimga/data/models/weather.dart';

/// Guards the shipped JSON: every item must survive the real parsers, and
/// the minimum amounts of content must be present.
void main() {
  String read(String name) => File('assets/data/$name').readAsStringSync();

  List<T> all<T>(String name, T? Function(JsonMap) parse) {
    final parsed = decodeItems(read(name), parse);
    final raw = asJsonMap(decodeJsonMap(read(name)))?['items'];
    expect(parsed.length, (raw is List) ? raw.length : -1, reason: '$name: no item may be skipped');
    return parsed;
  }

  test('places.json: >= 30 valid places with coordinates and both languages', () {
    final places = all('places.json', Place.fromJson);
    expect(places.length, greaterThanOrEqualTo(30));
    for (final p in places) {
      expect(p.lat, isNotNull, reason: p.id);
      expect(p.lon, isNotNull, reason: p.id);
      expect(p.name.de, isNotEmpty, reason: p.id);
      expect(p.name.en, isNotEmpty, reason: p.id);
      expect(p.description.de, isNotEmpty, reason: p.id);
      expect(p.description.en, isNotEmpty, reason: p.id);
    }
    expect(places.map((p) => p.id).toSet().length, places.length, reason: 'unique ids');
    expect(places.where((p) => p.indoor), isNotEmpty);
    expect(places.where((p) => p.free), isNotEmpty);
  });

  test('events.json: valid and all marked unverified', () {
    final events = all('events.json', CityEvent.fromJson);
    expect(events, isNotEmpty);
    expect(events.where((e) => e.category == 'christmas_market').length, greaterThanOrEqualTo(5));
    for (final e in events) {
      expect(e.verified, isFalse, reason: '${e.id} must be verified by a human');
    }
  });

  test('missions.json >= 20, bingo_items.json >= 30, phrases.json >= 15', () {
    expect(all('missions.json', Mission.fromJson).length, greaterThanOrEqualTo(20));
    expect(all('bingo_items.json', BingoItem.fromJson).length, greaterThanOrEqualTo(30));
    expect(all('phrases.json', Phrase.fromJson).length, greaterThanOrEqualTo(15));
  });

  test('walks.json: every walk has 3 stops', () {
    final walks = all('walks.json', GlimmerWalk.fromJson);
    expect(walks, isNotEmpty);
    for (final w in walks) {
      expect(w.stops, hasLength(3), reason: w.id);
    }
  });

  test('good_news.json: 5 sample items', () {
    final news = all('good_news.json', GoodNewsItem.fromJson);
    expect(news, hasLength(5));
    expect(news.every((n) => n.sample), isTrue);
  });

  test('demo_weather.json parses', () {
    final json = decodeJsonMap(read('demo_weather.json'));
    expect(json, isNotNull);
    expect(Weather.fromJson(json ?? const {}), isNotNull);
  });
}

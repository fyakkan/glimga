import 'dart:convert';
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

  test('events.json: valid; verified events have an official muenchen.de page and run this season', () {
    final events = all('events.json', CityEvent.fromJson);
    expect(events, isNotEmpty);
    expect(events.where((e) => e.category == 'christmas_market').length, greaterThanOrEqualTo(5));
    final raw = (jsonDecode(File('assets/data/events.json').readAsStringSync()) as Map<String, Object?>)['items'];
    final sources = {
      for (final item in raw is List ? raw : const <Object?>[])
        if (item is Map<String, Object?>) item['id']: item['source_url'],
    };
    for (final e in events) {
      // Nothing from a past season stays in the data.
      expect(e.endDate.isBefore(DateTime(2026, 11, 1)), isFalse, reason: '${e.id} is over');
      if (!e.verified) continue;
      expect(e.muenchenDeUrl, startsWith('https://www.muenchen.de/'), reason: e.id);
      expect('${sources[e.id]}', startsWith('https://'), reason: '${e.id}: source_url');
    }
  });

  test('Christkindlmarkt hours are exactly the official 2026 ones', () {
    final market = all('events.json', CityEvent.fromJson).firstWhere((e) => e.id == 'christkindlmarkt-marienplatz');
    expect(market.verified, isTrue);
    expect(market.startDate, DateTime(2026, 11, 20));
    expect(market.endDate, DateTime(2026, 12, 24));
    String window(DateTime d) {
      final h = market.hours.on(d);
      return h.isClosedOn(d) ? 'closed' : '${h.opensAt}-${h.closesAt}';
    }

    expect(window(DateTime(2026, 11, 28)), '10:00-21:00'); // Saturday
    expect(window(DateTime(2026, 11, 29)), '10:00-20:00'); // Sunday
    expect(window(DateTime(2026, 11, 22)), 'closed'); // Totensonntag
    expect(window(DateTime(2026, 12, 24)), '10:00-14:00'); // Christmas Eve
    expect(market.runsOn(DateTime(2026, 11, 22, 12)), isFalse);
  });

  test('missions.json >= 20, bingo_items.json >= 30, phrases.json >= 15', () {
    expect(all('missions.json', Mission.fromJson).length, greaterThanOrEqualTo(20));
    expect(all('bingo_items.json', BingoItem.fromJson).length, greaterThanOrEqualTo(30));
    expect(all('phrases.json', Phrase.fromJson).length, greaterThanOrEqualTo(15));
  });

  test('walks.json: every walk has 3-8 stops and a built path', () {
    final walks = all('walks.json', GlimmerWalk.fromJson);
    expect(walks, isNotEmpty);
    for (final w in walks) {
      expect(w.stops.length, inInclusiveRange(3, 8), reason: w.id);
      expect(w.path, isNotEmpty, reason: w.id);
    }
  });

  test('good_news.json: 3-5 real items, no samples', () {
    final news = all('good_news.json', GoodNewsItem.fromJson);
    expect(news.length, inInclusiveRange(3, 5));
    expect(news.any((n) => n.sample), isFalse);
  });

  test('demo_weather.json parses', () {
    final json = decodeJsonMap(read('demo_weather.json'));
    expect(json, isNotNull);
    expect(Weather.fromJson(json ?? const {}), isNotNull);
  });
}

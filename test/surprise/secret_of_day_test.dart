import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/core/json.dart';
import 'package:glimga/data/models/content_items.dart';
import 'package:glimga/features/smile_unlock/secret_of_day_card.dart';
import 'package:glimga/features/smile_unlock/surprise_state.dart';

void main() {
  final raw = File('assets/data/secrets.json').readAsStringSync();
  final secrets = decodeItems(raw, MunichSecret.fromJson);

  test('secrets.json: 15-20 secrets, both languages, every one with a source', () {
    final items = (jsonDecode(raw) as Map<String, Object?>)['items'];
    expect(secrets.length, (items is List) ? items.length : -1, reason: 'no secret may be skipped');
    expect(secrets.length, inInclusiveRange(15, 20));
    expect(secrets.map((s) => s.id).toSet().length, secrets.length, reason: 'unique ids');
    for (final s in secrets) {
      expect(s.title.de, isNotEmpty, reason: s.id);
      expect(s.title.en, isNotEmpty, reason: s.id);
      expect(s.story.de, isNotEmpty, reason: s.id);
      expect(s.story.en, isNotEmpty, reason: s.id);
      expect(s.place.de, isNotEmpty, reason: s.id);
      expect(s.mapsName, isNotEmpty, reason: s.id);
      expect(s.sourceUrl, startsWith('https://'), reason: s.id);
    }
  });

  test('a secret without a verifiable source is never shown', () {
    expect(
      MunichSecret.fromJson({
        'id': 'x',
        'title': {'de': 'T', 'en': 'T'},
        'story': {'de': 'S', 'en': 'S'},
        'place': {'de': 'P', 'en': 'P'},
        'source_url': 'http://example.com',
      }),
      isNull,
    );
    expect(MunichSecret.fromJson({'id': 'x'}), isNull);
  });

  test('secret of the day: same all day, changes daily, all seen before repeating', () {
    final morning = pickSecretOfTheDay(secrets, DateTime(2026, 11, 28, 7));
    final night = pickSecretOfTheDay(secrets, DateTime(2026, 11, 28, 23, 59));
    expect(morning?.id, night?.id);
    // Order of the input does not matter.
    expect(pickSecretOfTheDay(secrets.reversed.toList(), DateTime(2026, 11, 28))?.id, morning?.id);
    final seen = {
      for (var d = 0; d < secrets.length; d++) pickSecretOfTheDay(secrets, DateTime(2026, 11, 28).add(Duration(days: d)))?.id,
    };
    expect(seen.length, secrets.length);
    expect(pickSecretOfTheDay(const [], DateTime(2026, 11, 28)), isNull);
  });

  test('Show on map searches "<place>, München"', () {
    expect(
      googleMapsSearch('Frauenkirche').toString(),
      'https://www.google.com/maps/search/?api=1&query=Frauenkirche%2C+M%C3%BCnchen',
    );
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/core/json.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/data/models/content_items.dart';
import 'package:glimga/data/models/event.dart';
import 'package:glimga/data/models/place.dart';
import 'package:glimga/data/models/weather.dart';

void main() {
  group('decodeItems', () {
    test('broken JSON yields an empty list instead of throwing', () {
      expect(decodeItems('{not json', Place.fromJson), isEmpty);
      expect(decodeItems('', Place.fromJson), isEmpty);
    });

    test('accepts a bare list and an {items: [...]} object', () {
      const item = '{"id":"a","name":"A"}';
      expect(decodeItems('[$item]', Place.fromJson), hasLength(1));
      expect(decodeItems('{"items":[$item]}', Place.fromJson), hasLength(1));
    });

    test('wrong top-level type yields an empty list', () {
      expect(decodeItems('"hello"', Place.fromJson), isEmpty);
      expect(decodeItems('42', Place.fromJson), isEmpty);
      expect(decodeItems('{"items": "nope"}', Place.fromJson), isEmpty);
    });

    test('skips bad items and keeps good ones', () {
      const source = '''
      [
        {"id": "good", "name": {"de": "Gut", "en": "Good"}},
        "not an object",
        42,
        null,
        {"name": "missing id"},
        {"id": "no-name"},
        {"id": "good2", "name": "Also good"}
      ]''';
      final places = decodeItems(source, Place.fromJson);
      expect(places.map((p) => p.id), ['good', 'good2']);
    });

    test('a parser that throws only skips that item', () {
      final items = parseItems<String>(
        [
          {'id': 'ok'},
          {'id': 'boom'},
        ],
        (json) => json['id'] == 'boom' ? throw StateError('boom') : 'ok',
      );
      expect(items, ['ok']);
    });
  });

  group('Place.fromJson', () {
    test('missing fields get safe defaults', () {
      final p = Place.fromJson({'id': 'x', 'name': 'X'});
      expect(p, isNotNull);
      expect(p?.indoor, isFalse);
      expect(p?.free, isFalse);
      expect(p?.durationMinutes, 60);
      expect(p?.suitableFor, isEmpty);
      expect(p?.seasons, isEmpty);
      expect(p?.lat, isNull);
      expect(p?.phraseHint, isNull);
      expect(p?.muenchenDeUrl, isEmpty);
      expect(p?.hours.hasHours, isFalse);
    });

    test('wrong types are coerced or ignored, never thrown', () {
      final p = Place.fromJson({
        'id': 7,
        'name': {'de': 'Sieben', 'en': 7},
        'lat': '48.1',
        'lon': 'east',
        'indoor': 'yes',
        'free': 1,
        'duration_minutes': '45.6',
        'suitable_for': ['kids', 3, 'aliens', null],
        'seasons': 'winter',
        'opens_at': '25:00',
        'closes_at': '18:00',
        'closed_weekdays': [1, '7', 9, 'x'],
        'phrase_hint': {'phrase': 'Servus'},
        'muenchen_de_url': 'http://evil.example.com',
      });
      expect(p, isNotNull);
      expect(p?.id, '7');
      expect(p?.name.en, '7');
      expect(p?.lat, closeTo(48.1, 1e-9));
      expect(p?.lon, isNull);
      expect(p?.indoor, isTrue);
      expect(p?.free, isTrue);
      expect(p?.durationMinutes, 46);
      expect(p?.suitableFor, {Company.kids});
      expect(p?.seasons, {Season.winter});
      expect(p?.hours.opensAt, isNull);
      expect(p?.hours.closesAt, const ClockTime(18, 0));
      expect(p?.hours.closedWeekdays, {1, 7});
      expect(p?.phraseHint, isNull, reason: 'meaning is missing');
      expect(p?.muenchenDeUrl, isEmpty, reason: 'only https muenchen.de links');
    });

    test('negative duration falls back to the default', () {
      expect(Place.fromJson({'id': 'a', 'name': 'A', 'duration_minutes': -5})?.durationMinutes, 60);
    });

    test('accepts only https muenchen.de links', () {
      String url(String u) =>
          Place.fromJson({'id': 'a', 'name': 'A', 'muenchen_de_url': u})?.muenchenDeUrl ?? '';
      expect(url('https://www.muenchen.de/sehenswuerdigkeiten'), isNotEmpty);
      expect(url('https://stadt.muenchen.de/x'), isNotEmpty);
      expect(url('https://muenchen.de.evil.com/x'), isEmpty);
      expect(url('http://www.muenchen.de/x'), isEmpty);
    });
  });

  group('CityEvent.fromJson', () {
    test('requires a valid date range', () {
      JsonMap base(String start, String end) =>
          {'id': 'e', 'name': 'E', 'start_date': start, 'end_date': end};
      expect(CityEvent.fromJson(base('2026-11-23', '2026-12-24')), isNotNull);
      expect(CityEvent.fromJson(base('2026-12-24', '2026-11-23')), isNull, reason: 'end before start');
      expect(CityEvent.fromJson(base('2026-02-31', '2026-03-01')), isNull, reason: 'impossible date');
      expect(CityEvent.fromJson(base('soon', '2026-03-01')), isNull);
      expect(CityEvent.fromJson({'id': 'e', 'name': 'E'}), isNull);
    });

    test('verified defaults to false and free defaults to true', () {
      final e = CityEvent.fromJson({
        'id': 'e',
        'name': 'E',
        'start_date': '2026-11-23',
        'end_date': '2026-12-24',
      });
      expect(e?.verified, isFalse);
      expect(e?.free, isTrue);
    });

    test('runsOn respects the inclusive date range', () {
      final e = CityEvent.fromJson({
        'id': 'e',
        'name': 'E',
        'start_date': '2026-11-23',
        'end_date': '2026-12-24',
      });
      expect(e?.runsOn(DateTime(2026, 11, 23, 9)), isTrue);
      expect(e?.runsOn(DateTime(2026, 12, 24, 23)), isTrue);
      expect(e?.runsOn(DateTime(2026, 12, 25, 10)), isFalse);
      expect(e?.runsOn(DateTime(2026, 11, 22, 10)), isFalse);
    });
  });

  group('other content', () {
    test('walk needs at least two valid stops', () {
      final walk = GlimmerWalk.fromJson({
        'id': 'w',
        'title': 'W',
        'stops': [
          {'name': 'A', 'lat': 48.1, 'lon': 11.5},
          {'name': 'B', 'lat': 'bad', 'lon': 11.5},
          {'name': 'C', 'lat': 48.2, 'lon': 11.6},
        ],
      });
      expect(walk?.stops, hasLength(2));
      expect(
        GlimmerWalk.fromJson({
          'id': 'w',
          'title': 'W',
          'stops': [
            {'name': 'A', 'lat': 48.1, 'lon': 11.5},
          ],
        }),
        isNull,
      );
    });

    test('missions, bingo, phrases and news skip incomplete items', () {
      expect(Mission.fromJson({'id': 'm'}), isNull);
      expect(Mission.fromJson({'id': 'm', 'text': 'Smile'})?.text.en, 'Smile');
      expect(BingoItem.fromJson({'text': 'x'}), isNull);
      expect(Phrase.fromJson({'id': 'p', 'phrase': 'Servus'}), isNull);
      final news = GoodNewsItem.fromJson({
        'id': 'n',
        'headline': 'Good',
        'url': 'javascript:alert(1)',
        'date': 'yesterday',
      });
      expect(news?.url, isEmpty);
      expect(news?.date, isNull);
      expect(news?.sample, isFalse);
    });

    test('LocalizedText falls back to the other language', () {
      const de = LocalizedText(de: 'Hallo');
      expect(de.resolve(AppLanguage.en), 'Hallo');
      const en = LocalizedText(en: 'Hello');
      expect(en.resolve(AppLanguage.de), 'Hello');
      expect(LocalizedText.fromJson(42).isEmpty, isTrue);
    });
  });

  group('Weather', () {
    test('parses an Open-Meteo response', () {
      final w = Weather.fromOpenMeteo({
        'current': {
          'time': '2026-11-28T13:00',
          'temperature_2m': 3.6,
          'weather_code': 61,
          'is_day': 1,
          'wind_speed_10m': 12.0,
        },
      });
      expect(w?.condition, WeatherCondition.rain);
      expect(w?.roundedTemp, 4);
      expect(w?.isDay, isTrue);
    });

    test('Open-Meteo response without current block or temp is rejected', () {
      expect(Weather.fromOpenMeteo({}), isNull);
      expect(Weather.fromOpenMeteo({'current': 'x'}), isNull);
      expect(
        Weather.fromOpenMeteo({
          'current': {'weather_code': 0},
        }),
        isNull,
      );
    });

    test('unknown weather code maps to unknown (treated as dry)', () {
      final w = Weather.fromOpenMeteo({
        'current': {'temperature_2m': 10, 'weather_code': 1234},
      });
      expect(w?.condition, WeatherCondition.unknown);
      expect(w?.condition.isDry, isTrue);
    });

    test('WMO code mapping', () {
      expect(WeatherCondition.fromWmoCode(0), WeatherCondition.clear);
      expect(WeatherCondition.fromWmoCode(2), WeatherCondition.partlyCloudy);
      expect(WeatherCondition.fromWmoCode(45), WeatherCondition.fog);
      expect(WeatherCondition.fromWmoCode(53), WeatherCondition.drizzle);
      expect(WeatherCondition.fromWmoCode(81), WeatherCondition.rain);
      expect(WeatherCondition.fromWmoCode(73), WeatherCondition.snow);
      expect(WeatherCondition.fromWmoCode(86), WeatherCondition.snow);
      expect(WeatherCondition.fromWmoCode(95), WeatherCondition.thunderstorm);
    });

    test('own JSON round-trips and accepts snake_case conditions', () {
      const w = Weather(condition: WeatherCondition.snow, temperatureC: -2, windKmh: 5);
      final back = Weather.fromJson(w.toJson());
      expect(back?.condition, WeatherCondition.snow);
      expect(back?.temperatureC, -2);
      expect(
        Weather.fromJson({'condition': 'partly_cloudy', 'temperature_c': 4})?.condition,
        WeatherCondition.partlyCloudy,
      );
      expect(Weather.fromJson({'condition': 'clear'}), isNull, reason: 'temperature required');
    });
  });

  group('ClockTime / OpeningHours', () {
    test('parses valid times only', () {
      expect(ClockTime.tryParse('9:05'), const ClockTime(9, 5));
      expect(ClockTime.tryParse('24:00'), const ClockTime(24, 0));
      expect(ClockTime.tryParse('24:30'), isNull);
      expect(ClockTime.tryParse('12:60'), isNull);
      expect(ClockTime.tryParse('noon'), isNull);
      expect(ClockTime.tryParse(null), isNull);
    });

    test('closing after midnight is treated as open until midnight', () {
      final hours = OpeningHours(
        opensAt: ClockTime.tryParse('14:00'),
        closesAt: ClockTime.tryParse('01:00'),
      );
      expect(hours.minutesUntilClose(DateTime(2026, 11, 28, 22)), 120);
    });
  });
}

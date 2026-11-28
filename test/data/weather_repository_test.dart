import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/app_prefs.dart';
import 'package:glimga/data/models/weather.dart';
import 'package:glimga/data/weather_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _FakeBundle extends CachingAssetBundle {
  _FakeBundle(this.files);

  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    final text = files[key];
    if (text == null) throw StateError('missing $key');
    return ByteData.sublistView(utf8.encode(text));
  }
}

void main() {
  final demoBundle = _FakeBundle({
    'assets/data/demo_weather.json': '{"condition":"partly_cloudy","temperature_c":4}',
  });

  const okBody = '{"current":{"temperature_2m":12.3,"weather_code":0,"is_day":1}}';

  WeatherRepository repo(http.Client client, AppPrefs prefs, {AssetBundle? bundle}) => WeatherRepository(
        client: client,
        prefs: prefs,
        bundle: bundle ?? demoBundle,
        timeout: const Duration(milliseconds: 200),
      );

  test('live success is returned and cached', () async {
    final prefs = AppPrefs.inMemory();
    final result = await repo(MockClient((_) async => http.Response(okBody, 200)), prefs).load();
    expect(result.source, WeatherSource.live);
    expect(result.weather.condition, WeatherCondition.clear);
    expect(prefs.getString(PrefKeys.weatherCache), isNotNull);
  });

  test('HTTP error falls back to cache, then to demo weather', () async {
    final prefs = AppPrefs.inMemory();
    final failing = MockClient((_) async => http.Response('oops', 500));

    final first = await repo(failing, prefs).load();
    expect(first.source, WeatherSource.demo);
    expect(first.weather.roundedTemp, 4);

    await repo(MockClient((_) async => http.Response(okBody, 200)), prefs).load();
    final second = await repo(failing, prefs).load();
    expect(second.source, WeatherSource.cached);
    expect(second.weather.roundedTemp, 12);
  });

  test('timeout falls back instead of hanging', () async {
    final slow = MockClient((_) async {
      await Future<void>.delayed(const Duration(seconds: 2));
      return http.Response(okBody, 200);
    });
    final result = await repo(slow, AppPrefs.inMemory()).load();
    expect(result.source, WeatherSource.demo);
  });

  test('garbage body and thrown exceptions fall back', () async {
    final garbage = await repo(MockClient((_) async => http.Response('<html>', 200)), AppPrefs.inMemory()).load();
    expect(garbage.source, WeatherSource.demo);
    final throwing = await repo(MockClient((_) => throw const SocketLikeException()), AppPrefs.inMemory()).load();
    expect(throwing.source, WeatherSource.demo);
  });

  test('missing demo file still returns the built-in fallback', () async {
    final result = await repo(
      MockClient((_) async => http.Response('', 503)),
      AppPrefs.inMemory(),
      bundle: _FakeBundle({}),
    ).load();
    expect(result.source, WeatherSource.demo);
    expect(result.weather.condition, Weather.fallback.condition);
  });

  test('corrupt cache is ignored', () async {
    final prefs = AppPrefs.inMemory();
    await prefs.setString(PrefKeys.weatherCache, '{broken');
    final result = await repo(MockClient((_) async => http.Response('', 500)), prefs).load();
    expect(result.source, WeatherSource.demo);
  });
}

class SocketLikeException implements Exception {
  const SocketLikeException();
}

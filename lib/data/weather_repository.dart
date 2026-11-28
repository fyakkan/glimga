import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../core/json.dart';
import '../core/log.dart';
import '../core/sun.dart';
import 'app_prefs.dart';
import 'content_repository.dart';
import 'models/weather.dart';

enum WeatherSource {
  /// Fresh from Open-Meteo.
  live,

  /// Last successful Open-Meteo result, from shared_preferences.
  cached,

  /// Bundled demo_weather.json (offline, first launch).
  demo,
}

class WeatherResult {
  const WeatherResult(this.weather, this.source);

  final Weather weather;
  final WeatherSource source;
}

/// Open-Meteo client (no API key) with cache and offline fallback.
///
/// [load] never throws and always returns some weather.
class WeatherRepository {
  WeatherRepository({
    required http.Client client,
    required AppPrefs prefs,
    required AssetBundle bundle,
    this.timeout = const Duration(seconds: 5),
  })  : _client = client,
        _prefs = prefs,
        _bundle = bundle;

  final http.Client _client;
  final AppPrefs _prefs;
  final AssetBundle _bundle;
  final Duration timeout;

  static final Uri openMeteoUri = Uri.https('api.open-meteo.com', '/v1/forecast', {
    'latitude': '$munichLat',
    'longitude': '$munichLon',
    'current': 'temperature_2m,weather_code,is_day,wind_speed_10m',
    'timezone': 'Europe/Berlin',
  });

  Future<WeatherResult> load() async {
    final live = await fetchLive();
    if (live != null) {
      await _writeCache(live);
      return WeatherResult(live, WeatherSource.live);
    }
    final cached = readCache();
    if (cached != null) return WeatherResult(cached, WeatherSource.cached);
    return WeatherResult(await loadDemo(), WeatherSource.demo);
  }

  Future<Weather?> fetchLive() async {
    try {
      final response = await _client.get(openMeteoUri).timeout(timeout);
      if (response.statusCode != 200) {
        logWarn('Open-Meteo HTTP ${response.statusCode}');
        return null;
      }
      final json = decodeJsonMap(response.body);
      return json == null ? null : Weather.fromOpenMeteo(json);
    } on TimeoutException {
      logWarn('Open-Meteo timed out after ${timeout.inSeconds}s');
      return null;
    } on Object catch (error) {
      logWarn('Open-Meteo failed', error);
      return null;
    }
  }

  Weather? readCache() {
    final json = decodeJsonMap(_prefs.getString(PrefKeys.weatherCache));
    return json == null ? null : Weather.fromJson(json);
  }

  Future<void> _writeCache(Weather weather) async {
    await _prefs.setString(PrefKeys.weatherCache, jsonEncode(weather.toJson()));
    await _prefs.setInt(
      PrefKeys.weatherCacheTime,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  Future<Weather> loadDemo() async {
    try {
      final source = await _bundle.loadString(AssetPaths.demoWeather, cache: false);
      final json = decodeJsonMap(source);
      final weather = json == null ? null : Weather.fromJson(json);
      if (weather != null) return weather;
    } on Object catch (error) {
      logWarn('demo weather unavailable', error);
    }
    return Weather.fallback;
  }
}

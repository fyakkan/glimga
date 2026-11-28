import '../../core/json.dart';

enum WeatherCondition {
  clear,
  partlyCloudy,
  cloudy,
  fog,
  drizzle,
  rain,
  snow,
  thunderstorm,
  unknown;

  /// Maps WMO weather interpretation codes (used by Open-Meteo).
  static WeatherCondition fromWmoCode(int code) {
    if (code == 0) return clear;
    if (code == 1 || code == 2) return partlyCloudy;
    if (code == 3) return cloudy;
    if (code == 45 || code == 48) return fog;
    if (code >= 51 && code <= 57) return drizzle;
    if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) return rain;
    if ((code >= 71 && code <= 77) || code == 85 || code == 86) return snow;
    if (code >= 95 && code <= 99) return thunderstorm;
    return unknown;
  }

  static WeatherCondition? tryParse(String? value) {
    for (final c in values) {
      if (c.name == value) return c;
    }
    // Accept snake_case too ("partly_cloudy").
    final camel = value?.replaceAllMapped(
      RegExp('_([a-z])'),
      (m) => (m.group(1) ?? '').toUpperCase(),
    );
    for (final c in values) {
      if (c.name == camel) return c;
    }
    return null;
  }

  bool get isWet => this == drizzle || this == rain || this == thunderstorm;
  bool get isSnow => this == snow;
  bool get isDry => !isWet && !isSnow;
  bool get isSunny => this == clear || this == partlyCloudy;
}

/// Current weather in Munich.
class Weather {
  const Weather({
    required this.condition,
    required this.temperatureC,
    this.isDay = true,
    this.windKmh = 0,
    this.observedAt,
  });

  /// Used when nothing else is available (should never be needed because
  /// demo_weather.json ships with the app).
  static const Weather fallback = Weather(
    condition: WeatherCondition.cloudy,
    temperatureC: 10,
  );

  /// Parses an Open-Meteo `/v1/forecast?current=...` response. Returns
  /// `null` if the `current` block or temperature is missing.
  static Weather? fromOpenMeteo(JsonMap json) {
    final current = asJsonMap(json['current']);
    if (current == null) return null;
    final temp = readDoubleOrNull(current, 'temperature_2m');
    if (temp == null) return null;
    final code = readIntOrNull(current, 'weather_code');
    return Weather(
      condition: code == null ? WeatherCondition.unknown : WeatherCondition.fromWmoCode(code),
      temperatureC: temp,
      isDay: readBool(current, 'is_day', fallback: true),
      windKmh: readDouble(current, 'wind_speed_10m'),
      observedAt: DateTime.tryParse(readString(current, 'time')),
    );
  }

  /// Our own format (cache and demo_weather.json). Accepts either a
  /// `condition` name or a WMO `weather_code`.
  static Weather? fromJson(JsonMap json) {
    final temp = readDoubleOrNull(json, 'temperature_c');
    if (temp == null) return null;
    final code = readIntOrNull(json, 'weather_code');
    final condition = WeatherCondition.tryParse(readStringOrNull(json, 'condition')) ??
        (code == null ? WeatherCondition.unknown : WeatherCondition.fromWmoCode(code));
    return Weather(
      condition: condition,
      temperatureC: temp,
      isDay: readBool(json, 'is_day', fallback: true),
      windKmh: readDouble(json, 'wind_kmh'),
      observedAt: DateTime.tryParse(readString(json, 'observed_at')),
    );
  }

  final WeatherCondition condition;
  final double temperatureC;
  final bool isDay;
  final double windKmh;
  final DateTime? observedAt;

  int get roundedTemp => temperatureC.round();

  /// Below 8 °C we call it cold (Christmas market weather).
  bool get isCold => temperatureC < 8;

  bool get isWarm => temperatureC >= 18;

  bool get isHot => temperatureC >= 24;

  JsonMap toJson() => <String, Object?>{
        'condition': condition.name,
        'temperature_c': temperatureC,
        'is_day': isDay,
        'wind_kmh': windKmh,
        if (observedAt != null) 'observed_at': observedAt?.toIso8601String(),
      };

  Weather copyWith({WeatherCondition? condition, double? temperatureC}) => Weather(
        condition: condition ?? this.condition,
        temperatureC: temperatureC ?? this.temperatureC,
        isDay: isDay,
        windKmh: windKmh,
        observedAt: observedAt,
      );
}

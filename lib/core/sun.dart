import 'dart:math' as math;

/// Munich city centre (Marienplatz).
const double munichLat = 48.137;
const double munichLon = 11.575;

/// Sunrise and sunset in local (Munich) wall-clock time.
class SunTimes {
  const SunTimes({required this.sunrise, required this.sunset});

  final DateTime sunrise;
  final DateTime sunset;
}

/// Where we are in the day relative to sunset.
enum DaylightPhase {
  /// Daylight with more than [darkSoonWindow] left.
  day,

  /// Less than [darkSoonWindow] until sunset.
  darkSoon,

  /// After sunset (or before sunrise).
  dark,
}

const Duration darkSoonWindow = Duration(minutes: 90);

DaylightPhase daylightPhaseAt(DateTime now, SunTimes sun) {
  if (now.isBefore(sun.sunrise) || !now.isBefore(sun.sunset)) {
    return DaylightPhase.dark;
  }
  if (sun.sunset.difference(now) <= darkSoonWindow) {
    return DaylightPhase.darkSoon;
  }
  return DaylightPhase.day;
}

/// Approximate sunrise/sunset for [date] in Munich, in Munich local time.
///
/// Uses the NOAA approximation (accurate to a few minutes), so it works
/// offline and for simulated demo dates.
SunTimes sunTimesForMunich(DateTime date) =>
    sunTimesFor(date, lat: munichLat, lon: munichLon);

SunTimes sunTimesFor(
  DateTime date, {
  required double lat,
  required double lon,
}) {
  final dayOfYear = DateTime.utc(date.year, date.month, date.day)
          .difference(DateTime.utc(date.year))
          .inDays +
      1;
  const deg = math.pi / 180;
  final gamma = 2 * math.pi / 365 * (dayOfYear - 1);

  // Equation of time (minutes) and solar declination (radians).
  final eqTime = 229.18 *
      (0.000075 +
          0.001868 * math.cos(gamma) -
          0.032077 * math.sin(gamma) -
          0.014615 * math.cos(2 * gamma) -
          0.040849 * math.sin(2 * gamma));
  final decl = 0.006918 -
      0.399912 * math.cos(gamma) +
      0.070257 * math.sin(gamma) -
      0.006758 * math.cos(2 * gamma) +
      0.000907 * math.sin(2 * gamma) -
      0.002697 * math.cos(3 * gamma) +
      0.00148 * math.sin(3 * gamma);

  final latRad = lat * deg;
  final cosHourAngle = (math.cos(90.833 * deg) -
          math.sin(latRad) * math.sin(decl)) /
      (math.cos(latRad) * math.cos(decl));
  // Clamp: Munich never has polar day/night, but stay safe.
  final hourAngle = math.acos(cosHourAngle.clamp(-1.0, 1.0)) / deg;

  final solarNoonUtcMinutes = 720 - 4 * lon - eqTime;
  final sunriseUtc = solarNoonUtcMinutes - 4 * hourAngle;
  final sunsetUtc = solarNoonUtcMinutes + 4 * hourAngle;

  final offsetMinutes = berlinUtcOffsetHours(date) * 60;
  final midnight = DateTime(date.year, date.month, date.day);
  return SunTimes(
    sunrise: midnight.add(Duration(minutes: (sunriseUtc + offsetMinutes).round())),
    sunset: midnight.add(Duration(minutes: (sunsetUtc + offsetMinutes).round())),
  );
}

/// UTC offset of Europe/Berlin on [date] (1 in winter, 2 in summer).
///
/// Summer time runs from the last Sunday in March to the last Sunday in
/// October. Day-level precision is enough for sunset maths.
int berlinUtcOffsetHours(DateTime date) {
  final day = DateTime.utc(date.year, date.month, date.day);
  final start = _lastSunday(date.year, 3);
  final end = _lastSunday(date.year, 10);
  return (!day.isBefore(start) && day.isBefore(end)) ? 2 : 1;
}

DateTime _lastSunday(int year, int month) {
  final lastDay = DateTime.utc(year, month + 1, 0);
  // DateTime.weekday: Monday = 1 ... Sunday = 7.
  return lastDay.subtract(Duration(days: lastDay.weekday % 7));
}

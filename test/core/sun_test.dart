import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/core/sun.dart';

void main() {
  int minutes(DateTime t) => t.hour * 60 + t.minute;

  test('Munich sunset on 28 Nov is about 16:24', () {
    final sun = sunTimesForMunich(DateTime(2026, 11, 28));
    expect(minutes(sun.sunset), closeTo(16 * 60 + 24, 8));
    expect(minutes(sun.sunrise), closeTo(7 * 60 + 38, 8));
  });

  test('Munich sunset at midsummer is about 21:17 (summer time)', () {
    final sun = sunTimesForMunich(DateTime(2026, 6, 21));
    expect(minutes(sun.sunset), closeTo(21 * 60 + 17, 8));
  });

  test('Berlin offset switches on the last Sundays of March and October', () {
    expect(berlinUtcOffsetHours(DateTime(2026, 3, 28)), 1);
    expect(berlinUtcOffsetHours(DateTime(2026, 3, 29)), 2);
    expect(berlinUtcOffsetHours(DateTime(2026, 10, 24)), 2);
    expect(berlinUtcOffsetHours(DateTime(2026, 10, 25)), 1);
  });

  test('daylight phases', () {
    final sun = sunTimesForMunich(DateTime(2026, 11, 28));
    expect(daylightPhaseAt(DateTime(2026, 11, 28, 12), sun), DaylightPhase.day);
    expect(daylightPhaseAt(DateTime(2026, 11, 28, 15, 30), sun), DaylightPhase.darkSoon);
    expect(daylightPhaseAt(DateTime(2026, 11, 28, 18), sun), DaylightPhase.dark);
    expect(daylightPhaseAt(DateTime(2026, 11, 28, 6), sun), DaylightPhase.dark);
  });
}

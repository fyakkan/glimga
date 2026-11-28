import '../../core/json.dart';

/// App languages. The enum name is the ISO language code.
enum AppLanguage {
  de,
  en;

  static AppLanguage? tryParse(String? value) {
    for (final lang in values) {
      if (lang.name == value) return lang;
    }
    return null;
  }
}

/// Who the user is going out with.
enum Company {
  alone,
  kids,
  friends,
  partner,
  grandparents;

  static Company? tryParse(String? value) {
    for (final c in values) {
      if (c.name == value) return c;
    }
    return null;
  }
}

enum Season {
  spring,
  summer,
  autumn,
  winter;

  static Season? tryParse(String? value) {
    for (final s in values) {
      if (s.name == value) return s;
    }
    return null;
  }

  static Season ofDate(DateTime date) => switch (date.month) {
        3 || 4 || 5 => Season.spring,
        6 || 7 || 8 => Season.summer,
        9 || 10 || 11 => Season.autumn,
        _ => Season.winter,
      };
}

/// Christmas market season in Munich: roughly mid November to 24 December
/// (Tollwood and a few markets run until New Year).
bool isChristmasSeason(DateTime date) {
  if (date.month == 12) return true;
  return date.month == 11 && date.day >= 15;
}

/// Text in German and English. Falls back to the other language when one is
/// missing, so the UI never shows an empty string if any text exists.
class LocalizedText {
  const LocalizedText({this.de = '', this.en = ''});

  const LocalizedText.same(String text)
      : de = text,
        en = text;

  /// Accepts `{"de": "...", "en": "..."}` or a plain string.
  factory LocalizedText.fromJson(Object? raw) {
    if (raw is String) return LocalizedText.same(raw.trim());
    final map = asJsonMap(raw);
    if (map == null) return const LocalizedText();
    return LocalizedText(de: readString(map, 'de'), en: readString(map, 'en'));
  }

  final String de;
  final String en;

  bool get isEmpty => de.isEmpty && en.isEmpty;
  bool get isNotEmpty => !isEmpty;

  String resolve(AppLanguage language) {
    final primary = language == AppLanguage.de ? de : en;
    if (primary.isNotEmpty) return primary;
    return language == AppLanguage.de ? en : de;
  }

  JsonMap toJson() => <String, Object?>{'de': de, 'en': en};
}

/// A wall-clock time of day such as 10:00.
class ClockTime implements Comparable<ClockTime> {
  const ClockTime(this.hour, this.minute);

  /// Parses "HH:mm" (also "H:mm" and "24:00"). Returns `null` when invalid.
  static ClockTime? tryParse(String? value) {
    if (value == null) return null;
    final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(value.trim());
    if (match == null) return null;
    final hour = int.tryParse(match.group(1) ?? '');
    final minute = int.tryParse(match.group(2) ?? '');
    if (hour == null || minute == null) return null;
    if (hour < 0 || hour > 24 || minute < 0 || minute > 59) return null;
    if (hour == 24 && minute != 0) return null;
    return ClockTime(hour, minute);
  }

  final int hour;
  final int minute;

  int get minutesOfDay => hour * 60 + minute;

  static int minutesOf(DateTime t) => t.hour * 60 + t.minute;

  String format() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  @override
  int compareTo(ClockTime other) => minutesOfDay.compareTo(other.minutesOfDay);

  @override
  bool operator ==(Object other) =>
      other is ClockTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  @override
  String toString() => format();
}

/// One day's window, e.g. "10:00-20:00"; `null` window = closed all day.
class DayHours {
  const DayHours({this.opensAt, this.closesAt, this.closed = false});

  static const closedDay = DayHours(closed: true);

  /// "closed" or "HH:MM-HH:MM"; anything else is ignored (`null`).
  static DayHours? tryParse(Object? raw) {
    if (raw is! String) return null;
    final v = raw.trim().toLowerCase();
    if (v == 'closed') return closedDay;
    final parts = v.split('-');
    if (parts.length != 2) return null;
    final open = ClockTime.tryParse(parts[0].trim());
    final close = ClockTime.tryParse(parts[1].trim());
    if (open == null || close == null) return null;
    return DayHours(opensAt: open, closesAt: close);
  }

  final ClockTime? opensAt;
  final ClockTime? closesAt;
  final bool closed;
}

/// Opening hours shared by places and events.
///
/// Missing [opensAt]/[closesAt] means "always open" (parks, squares).
/// Optional overrides: [weekdayHours] (e.g. Sundays close earlier) and
/// [dateHours] (e.g. Christmas Eve, a single closed day) – use [on] to get
/// the plain hours that apply on one day.
class OpeningHours {
  const OpeningHours({
    this.opensAt,
    this.closesAt,
    this.closedWeekdays = const {},
    this.weekdayHours = const {},
    this.dateHours = const {},
  });

  factory OpeningHours.fromJson(JsonMap json) {
    final weekdays = readIntList(json, 'closed_weekdays')
        .where((d) => d >= DateTime.monday && d <= DateTime.sunday)
        .toSet();
    final byWeekday = <int, DayHours>{};
    for (final e in (asJsonMap(json['weekday_hours']) ?? const <String, Object?>{}).entries) {
      final day = int.tryParse(e.key);
      final hours = DayHours.tryParse(e.value);
      if (day != null && day >= DateTime.monday && day <= DateTime.sunday && hours != null) byWeekday[day] = hours;
    }
    final byDate = <String, DayHours>{};
    for (final e in (asJsonMap(json['date_hours']) ?? const <String, Object?>{}).entries) {
      final hours = DayHours.tryParse(e.value);
      if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(e.key) && hours != null) byDate[e.key] = hours;
    }
    return OpeningHours(
      opensAt: ClockTime.tryParse(readStringOrNull(json, 'opens_at')),
      closesAt: ClockTime.tryParse(readStringOrNull(json, 'closes_at')),
      closedWeekdays: weekdays,
      weekdayHours: byWeekday,
      dateHours: byDate,
    );
  }

  final ClockTime? opensAt;
  final ClockTime? closesAt;

  /// 1 = Monday ... 7 = Sunday.
  final Set<int> closedWeekdays;

  /// Different hours on some weekdays (1 = Monday ... 7 = Sunday).
  final Map<int, DayHours> weekdayHours;

  /// Different hours on single dates, keyed "YYYY-MM-DD" (wins over
  /// [weekdayHours] and [closedWeekdays]).
  final Map<String, DayHours> dateHours;

  static String dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// The plain hours that apply on [day] (overrides resolved). Only valid
  /// for that one day.
  OpeningHours on(DateTime day) {
    if (weekdayHours.isEmpty && dateHours.isEmpty) return this;
    final special = dateHours[dateKey(day)] ??
        (closedWeekdays.contains(day.weekday) ? DayHours.closedDay : weekdayHours[day.weekday]);
    if (special == null) return OpeningHours(opensAt: opensAt, closesAt: closesAt);
    if (special.closed) return OpeningHours(closedWeekdays: {day.weekday});
    return OpeningHours(opensAt: special.opensAt, closesAt: special.closesAt);
  }

  bool get hasHours => opensAt != null || closesAt != null;

  bool isClosedOn(DateTime day) {
    final special = dateHours[dateKey(day)];
    if (special != null) return special.closed;
    return closedWeekdays.contains(day.weekday);
  }

  /// Closing minute of day. A closing time at or before the opening time
  /// (e.g. 14:00-01:00) is treated as open until midnight.
  int get _closingMinute {
    final close = closesAt;
    if (close == null) return 24 * 60;
    final open = opensAt;
    if (open != null && close.minutesOfDay <= open.minutesOfDay) return 24 * 60;
    return close.minutesOfDay;
  }

  /// Minutes until closing from [now]; `null` when there is no closing time.
  int? minutesUntilClose(DateTime now) {
    if (closesAt == null) return null;
    return _closingMinute - ClockTime.minutesOf(now);
  }

  /// Minutes until opening from [now]; 0 or less means already open.
  int minutesUntilOpen(DateTime now) {
    final open = opensAt;
    if (open == null) return 0;
    return open.minutesOfDay - ClockTime.minutesOf(now);
  }
}

/// A small Bavarian phrase with its meaning, e.g. "Servus" = hello / bye.
class PhraseHint {
  const PhraseHint({required this.phrase, required this.meaning});

  static PhraseHint? fromJson(Object? raw) {
    final json = asJsonMap(raw);
    if (json == null) return null;
    final phrase = readString(json, 'phrase');
    final meaning = LocalizedText.fromJson(json['meaning']);
    if (phrase.isEmpty || meaning.isEmpty) return null;
    return PhraseHint(phrase: phrase, meaning: meaning);
  }

  final String phrase;
  final LocalizedText meaning;
}

Set<Company> readCompanies(JsonMap json, String key) => readStringList(json, key)
    .map(Company.tryParse)
    .whereType<Company>()
    .toSet();

Set<Season> readSeasons(JsonMap json, String key) => readStringList(json, key)
    .map(Season.tryParse)
    .whereType<Season>()
    .toSet();

/// Only accept https links to muenchen.de; anything else becomes empty.
String readMuenchenDeUrl(JsonMap json, String key) {
  final value = readString(json, key);
  if (value.isEmpty) return '';
  final uri = Uri.tryParse(value);
  if (uri == null || uri.scheme != 'https') return '';
  final host = uri.host.toLowerCase();
  final ok = host == 'muenchen.de' ||
      host.endsWith('.muenchen.de');
  return ok ? value : '';
}

/// Valid WGS84 coordinate or `null`.
double? readLatitude(JsonMap json, String key) {
  final v = readDoubleOrNull(json, key);
  return (v != null && v >= -90 && v <= 90) ? v : null;
}

double? readLongitude(JsonMap json, String key) {
  final v = readDoubleOrNull(json, key);
  return (v != null && v >= -180 && v <= 180) ? v : null;
}

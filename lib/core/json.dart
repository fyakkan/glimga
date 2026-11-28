import 'dart:convert';

import 'log.dart';

/// A decoded JSON object with string keys.
typedef JsonMap = Map<String, Object?>;

/// Converts any decoded JSON value into a [JsonMap], or `null` if it is not a
/// map. Non-string keys are dropped.
JsonMap? asJsonMap(Object? value) {
  if (value is! Map) return null;
  final out = <String, Object?>{};
  value.forEach((Object? key, Object? v) {
    if (key is String) out[key] = v;
  });
  return out;
}

/// Reads a trimmed string. Numbers and bools are converted to text.
String readString(JsonMap json, String key, {String fallback = ''}) {
  final value = json[key];
  if (value is String) return value.trim();
  if (value is num || value is bool) return value.toString();
  return fallback;
}

/// Like [readString] but returns `null` for missing or empty values.
String? readStringOrNull(JsonMap json, String key) {
  final value = readString(json, key);
  return value.isEmpty ? null : value;
}

int readInt(JsonMap json, String key, {int fallback = 0}) {
  return readIntOrNull(json, key) ?? fallback;
}

int? readIntOrNull(JsonMap json, String key) {
  final value = json[key];
  if (value is int) return value;
  if (value is double && value.isFinite) return value.round();
  if (value is String) {
    final trimmed = value.trim();
    return int.tryParse(trimmed) ?? double.tryParse(trimmed)?.round();
  }
  return null;
}

double? readDoubleOrNull(JsonMap json, String key) {
  final value = json[key];
  if (value is num) {
    final d = value.toDouble();
    return d.isFinite ? d : null;
  }
  if (value is String) {
    final d = double.tryParse(value.trim());
    return (d != null && d.isFinite) ? d : null;
  }
  return null;
}

double readDouble(JsonMap json, String key, {double fallback = 0}) {
  return readDoubleOrNull(json, key) ?? fallback;
}

bool readBool(JsonMap json, String key, {bool fallback = false}) {
  final value = json[key];
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    switch (value.trim().toLowerCase()) {
      case 'true':
      case 'yes':
      case '1':
        return true;
      case 'false':
      case 'no':
      case '0':
        return false;
    }
  }
  return fallback;
}

/// Reads a list of non-empty strings. A single string becomes a 1-item list.
List<String> readStringList(JsonMap json, String key) {
  final value = json[key];
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? const <String>[] : <String>[trimmed];
  }
  if (value is! List) return const <String>[];
  return value
      .whereType<String>()
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList(growable: false);
}

List<int> readIntList(JsonMap json, String key) {
  final value = json[key];
  if (value is! List) return const <int>[];
  final out = <int>[];
  for (final item in value) {
    if (item is int) {
      out.add(item);
    } else if (item is double && item.isFinite) {
      out.add(item.round());
    } else if (item is String) {
      final parsed = int.tryParse(item.trim());
      if (parsed != null) out.add(parsed);
    }
  }
  return out;
}

/// Parses a list of items. Accepts either a JSON list or an object with an
/// `items` list. Items that are not objects, return `null` from [parse] or
/// throw are skipped and logged. Never throws.
List<T> parseItems<T>(
  Object? raw,
  T? Function(JsonMap json) parse, {
  String label = 'items',
}) {
  Object? listValue = raw;
  final asMap = asJsonMap(raw);
  if (asMap != null) listValue = asMap['items'];
  if (listValue is! List) {
    logWarn('$label: expected a list, got ${listValue.runtimeType}');
    return <T>[];
  }
  final out = <T>[];
  var index = 0;
  for (final entry in listValue) {
    final map = asJsonMap(entry);
    if (map == null) {
      logWarn('$label[$index]: not an object, skipped');
    } else {
      try {
        final item = parse(map);
        if (item == null) {
          logWarn('$label[$index]: invalid, skipped');
        } else {
          out.add(item);
        }
      } on Object catch (error, stackTrace) {
        logWarn('$label[$index]: failed to parse, skipped', error, stackTrace);
      }
    }
    index++;
  }
  return out;
}

/// Decodes a JSON source string and parses its items. Broken JSON yields an
/// empty list. Never throws.
List<T> decodeItems<T>(
  String source,
  T? Function(JsonMap json) parse, {
  String label = 'items',
}) {
  final Object? decoded;
  try {
    decoded = jsonDecode(source);
  } on FormatException catch (error) {
    logWarn('$label: invalid JSON', error);
    return <T>[];
  }
  return parseItems(decoded, parse, label: label);
}

/// Decodes a JSON object string. Returns `null` on any problem.
JsonMap? decodeJsonMap(String? source) {
  if (source == null || source.isEmpty) return null;
  try {
    return asJsonMap(jsonDecode(source));
  } on FormatException catch (error) {
    logWarn('invalid JSON object', error);
    return null;
  }
}

import 'package:shared_preferences/shared_preferences.dart';

import '../core/log.dart';

/// Thin wrapper around [SharedPreferences] that never throws.
///
/// If the platform store is unavailable (or a key holds an unexpected type)
/// values are kept in memory for this session, so the app keeps working.
class AppPrefs {
  AppPrefs(this._prefs);

  /// Memory-only store, used in tests and as a last-resort fallback.
  AppPrefs.inMemory() : _prefs = null;

  final SharedPreferences? _prefs;
  final Map<String, Object> _memory = <String, Object>{};

  static Future<AppPrefs> load() async {
    try {
      return AppPrefs(await SharedPreferences.getInstance());
    } on Object catch (error, stackTrace) {
      logWarn('SharedPreferences unavailable, using memory', error, stackTrace);
      return AppPrefs.inMemory();
    }
  }

  T? _read<T>(String key, T? Function(SharedPreferences p) reader) {
    final prefs = _prefs;
    if (prefs != null) {
      try {
        final value = reader(prefs);
        if (value != null) return value;
      } on Object catch (error) {
        logWarn('prefs read failed for $key', error);
      }
    }
    final value = _memory[key];
    return value is T ? value : null;
  }

  Future<void> _write(
    String key,
    Object value,
    Future<bool> Function(SharedPreferences p) writer,
  ) async {
    _memory[key] = value;
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      await writer(prefs);
    } on Object catch (error) {
      logWarn('prefs write failed for $key', error);
    }
  }

  String? getString(String key) => _read<String>(key, (p) => p.getString(key));

  bool? getBool(String key) => _read<bool>(key, (p) => p.getBool(key));

  int? getInt(String key) => _read<int>(key, (p) => p.getInt(key));

  List<String>? getStringList(String key) =>
      _read<List<String>>(key, (p) => p.getStringList(key));

  Future<void> setString(String key, String value) =>
      _write(key, value, (p) => p.setString(key, value));

  Future<void> setBool(String key, {required bool value}) =>
      _write(key, value, (p) => p.setBool(key, value));

  Future<void> setInt(String key, int value) =>
      _write(key, value, (p) => p.setInt(key, value));

  Future<void> setStringList(String key, List<String> value) =>
      _write(key, List<String>.unmodifiable(value), (p) => p.setStringList(key, value));

  Future<void> remove(String key) async {
    _memory.remove(key);
    try {
      await _prefs?.remove(key);
    } on Object catch (error) {
      logWarn('prefs remove failed for $key', error);
    }
  }
}

/// All preference keys in one place.
abstract final class PrefKeys {
  static const onboardingDone = 'onboarding_done';
  static const language = 'language';
  static const isLocal = 'is_local';
  static const defaultCompany = 'default_company';
  static const savedSuggestions = 'saved_suggestions_v1';
  static const weatherCache = 'weather_cache_v1';
  static const weatherCacheTime = 'weather_cache_time_v1';
}

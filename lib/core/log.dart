import 'dart:developer' as developer;

/// Tiny logger that works in pure Dart (engine, models) and in Flutter.
///
/// Uses `dart:developer` so nothing is printed in release builds' stdout and
/// the `avoid_print` lint stays happy.
void logInfo(String message) {
  developer.log(message, name: 'glimga');
}

void logWarn(String message, [Object? error, StackTrace? stackTrace]) {
  developer.log(
    message,
    name: 'glimga',
    level: 900,
    error: error,
    stackTrace: stackTrace,
  );
}

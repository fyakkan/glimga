import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'app_prefs.dart';
import 'content_repository.dart';
import 'models/common.dart';
import 'weather_repository.dart';

/// Overridden in `main()` with the real SharedPreferences-backed store.
/// The default is memory-only, so nothing ever crashes if it is not.
final appPrefsProvider = Provider<AppPrefs>((ref) => AppPrefs.inMemory());

final assetBundleProvider = Provider<AssetBundle>((ref) => rootBundle);

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

/// Current time source; overridden in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Device language, used as the default before onboarding.
final deviceLanguageProvider = Provider<AppLanguage>((ref) {
  final code = ui.PlatformDispatcher.instance.locale.languageCode;
  return code == 'de' ? AppLanguage.de : AppLanguage.en;
});

final contentRepositoryProvider = Provider<ContentRepository>(
  (ref) => ContentRepository(ref.watch(assetBundleProvider)),
);

/// All bundled content. Never fails: broken files become empty lists.
final contentProvider = FutureProvider<ContentBundle>(
  (ref) => ref.watch(contentRepositoryProvider).loadAll(),
);

final weatherRepositoryProvider = Provider<WeatherRepository>(
  (ref) => WeatherRepository(
    client: ref.watch(httpClientProvider),
    prefs: ref.watch(appPrefsProvider),
    bundle: ref.watch(assetBundleProvider),
  ),
);

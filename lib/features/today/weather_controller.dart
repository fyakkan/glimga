import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/weather_repository.dart';

class WeatherState {
  const WeatherState({this.result, this.loading = false});

  /// Best weather we have so far (cached, live or demo). `null` only on a
  /// very first launch while the first request is running.
  final WeatherResult? result;
  final bool loading;
}

/// Shows the cached weather instantly, then refreshes from Open-Meteo in the
/// background, so the UI is never blocked.
class WeatherController extends Notifier<WeatherState> {
  @override
  WeatherState build() {
    final repo = ref.watch(weatherRepositoryProvider);
    final cached = repo.readCache();
    unawaited(Future<void>.microtask(refresh));
    return WeatherState(
      result: cached == null ? null : WeatherResult(cached, WeatherSource.cached),
      loading: true,
    );
  }

  Future<void> refresh() async {
    if (!ref.mounted) return;
    state = WeatherState(result: state.result, loading: true);
    final result = await ref.read(weatherRepositoryProvider).load();
    if (!ref.mounted) return;
    state = WeatherState(result: result);
  }
}

final weatherProvider =
    NotifierProvider<WeatherController, WeatherState>(WeatherController.new);

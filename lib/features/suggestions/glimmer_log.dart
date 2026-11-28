import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/app_prefs.dart';
import '../../data/providers.dart';
import '../mission/mission_state.dart';
import 'suggestions_controller.dart';

/// Every "I'll do it" (swipe right or button) on this device, with its time.
/// Real data only: nothing is estimated or synced.
class GlimmerLogController extends Notifier<List<DateTime>> {
  static const _keepDays = 60;

  @override
  List<DateTime> build() {
    final raw = ref.watch(appPrefsProvider).getStringList(PrefKeys.glimmerLog) ?? const <String>[];
    return raw.map(DateTime.tryParse).whereType<DateTime>().toList(growable: false);
  }

  Future<void> record() async {
    final now = ref.read(clockProvider)();
    final cutoff = now.subtract(const Duration(days: _keepDays));
    state = [...state.where((t) => t.isAfter(cutoff)), now];
    await ref
        .read(appPrefsProvider)
        .setStringList(PrefKeys.glimmerLog, state.map((t) => t.toIso8601String()).toList());
  }
}

final glimmerLogProvider =
    NotifierProvider<GlimmerLogController, List<DateTime>>(GlimmerLogController.new);

/// Entries since Monday 00:00 of the week containing [now].
int countThisWeek(List<DateTime> log, DateTime now) {
  final monday = DateTime(now.year, now.month, now.day - (now.weekday - DateTime.monday));
  final end = now.add(const Duration(minutes: 1));
  return log.where((t) => !t.isBefore(monday) && t.isBefore(end)).length;
}

/// "I'll do it" taps plus done tiny missions this week.
final glimmersThisWeekProvider = Provider<int>(
  (ref) =>
      countThisWeek(ref.watch(glimmerLogProvider), ref.watch(nowProvider)) +
      countMissionsThisWeek(ref.watch(missionLogProvider).dates, ref.watch(effectiveNowProvider)),
);

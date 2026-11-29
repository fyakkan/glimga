import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/app_prefs.dart';
import '../../data/providers.dart';
import '../suggestions/suggestions_controller.dart';

/// Step-by-step progress of today's walks on this device.
class WalkProgress {
  const WalkProgress({required this.date, this.steps = const {}, this.done = const {}});

  /// Date key the [steps] belong to ("2026-11-28").
  final String date;

  /// Walk id -> index of the stop the user is walking to.
  final Map<String, int> steps;

  /// Every finished walk: entries "date=walk-id".
  final Set<String> done;

  int stepOf(String walkId) => steps[walkId] ?? 0;

  bool finishedToday(String walkId) => done.contains('$date=$walkId');

  static Map<String, int> parseSteps(List<String>? raw) {
    final out = <String, int>{};
    for (final entry in raw ?? const <String>[]) {
      final i = entry.lastIndexOf('=');
      if (i <= 0) continue;
      final step = int.tryParse(entry.substring(i + 1));
      if (step == null || step < 0) continue;
      out[entry.substring(0, i)] = step;
    }
    return out;
  }

  static List<String> encodeSteps(Map<String, int> steps) => [for (final e in steps.entries) '${e.key}=${e.value}'];
}

/// Finished walks since Monday 00:00 of the week containing [today].
int countWalksThisWeek(Set<String> done, DateTime today) {
  final start = DateTime(today.year, today.month, today.day);
  final monday = DateTime(start.year, start.month, start.day - (start.weekday - DateTime.monday));
  final days = <String>{
    for (var d = monday; !d.isAfter(start); d = DateTime(d.year, d.month, d.day + 1)) dateKey(d),
  };
  return done.where((e) => e.length > 10 && e[10] == '=' && days.contains(e.substring(0, 10))).length;
}

class WalkProgressController extends Notifier<WalkProgress> {
  static const _keepDone = 120;

  @override
  WalkProgress build() {
    final prefs = ref.watch(appPrefsProvider);
    final date = dateKey(ref.watch(effectiveNowProvider));
    return WalkProgress(
      date: date,
      steps: WalkProgress.parseSteps(prefs.getStringList('${PrefKeys.walkProgressPrefix}$date')),
      done: (prefs.getStringList(PrefKeys.walkDone) ?? const <String>[]).toSet(),
    );
  }

  Future<void> _saveSteps(Map<String, int> steps) async {
    state = WalkProgress(date: state.date, steps: Map.unmodifiable(steps), done: state.done);
    await ref
        .read(appPrefsProvider)
        .setStringList('${PrefKeys.walkProgressPrefix}${state.date}', WalkProgress.encodeSteps(steps));
  }

  /// "I'm here": on to the next stop. Returns true when this finished the
  /// walk (then it counts as a glimmer – once per walk and day).
  Future<bool> advance(String walkId, int stopCount) async {
    final current = state.stepOf(walkId);
    if (stopCount <= 0 || current >= stopCount) return false;
    final next = math.min(current + 1, stopCount);
    await _saveSteps({...state.steps, walkId: next});
    if (next < stopCount) return false;
    final entry = '${state.date}=$walkId';
    if (!state.done.contains(entry)) {
      final sorted = [...state.done, entry]..sort();
      final kept = sorted.skip(math.max(0, sorted.length - _keepDone)).toSet();
      state = WalkProgress(date: state.date, steps: state.steps, done: kept);
      await ref.read(appPrefsProvider).setStringList(PrefKeys.walkDone, kept.toList());
    }
    return true;
  }

  /// Back to stop 1. A walk finished earlier today still counts.
  Future<void> restart(String walkId) => _saveSteps({...state.steps}..remove(walkId));

  /// "Start today fresh": every walk back to stop 1 (finished walks still
  /// count for the glimmers).
  Future<void> restartAll() => _saveSteps(const {});
}

final walkProgressProvider = NotifierProvider<WalkProgressController, WalkProgress>(WalkProgressController.new);

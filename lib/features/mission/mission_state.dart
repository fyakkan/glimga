import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/app_prefs.dart';
import '../../data/models/common.dart';
import '../../data/models/content_items.dart';
import '../../data/models/weather.dart';
import '../../data/providers.dart';
import '../suggestions/suggestions_controller.dart';

/// Mission for [date]: the same for everyone on that day. Missions for the
/// current season (or all year) qualify; on wet or snowy days outdoor
/// missions are left out as long as something else is left.
Mission? pickMission(List<Mission> all, DateTime date, {Weather? weather}) {
  if (all.isEmpty) return null;
  final season = Season.ofDate(date);
  final inSeason = all.where((m) => m.seasons.isEmpty || m.seasons.contains(season)).toList();
  var pool = inSeason.isEmpty ? [...all] : inSeason;
  final dry = weather?.condition.isDry ?? true;
  if (!dry) {
    final indoor = pool.where((m) => !m.outdoor).toList();
    if (indoor.isNotEmpty) pool = indoor;
  }
  pool.sort((a, b) => a.id.compareTo(b.id));
  final seed = date.year * 10000 + date.month * 100 + date.day;
  return pool[math.Random(seed).nextInt(pool.length)];
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Consecutive days with a done mission, ending today (or yesterday, if
/// today's mission is still open – the streak is not lost until the day is
/// over).
int computeStreak(Set<String> doneDates, DateTime today) {
  final start = _day(today);
  var offset = doneDates.contains(dateKey(start)) ? 0 : 1;
  var streak = 0;
  while (doneDates.contains(dateKey(DateTime(start.year, start.month, start.day - offset)))) {
    streak++;
    offset++;
  }
  return streak;
}

/// Done missions since Monday 00:00 of the week containing [today].
int countMissionsThisWeek(Set<String> doneDates, DateTime today) {
  final start = _day(today);
  final monday = DateTime(start.year, start.month, start.day - (start.weekday - DateTime.monday));
  var count = 0;
  for (var d = monday; !d.isAfter(start); d = DateTime(d.year, d.month, d.day + 1)) {
    if (doneDates.contains(dateKey(d))) count++;
  }
  return count;
}

/// Done missions on this device: date key -> mission id.
class MissionLog {
  const MissionLog(this.done);

  final Map<String, String> done;

  Set<String> get dates => done.keys.toSet();

  static MissionLog parse(List<String>? raw) {
    final map = <String, String>{};
    for (final entry in raw ?? const <String>[]) {
      final i = entry.indexOf('=');
      if (i != 10) continue; // "2026-11-28=id"
      map[entry.substring(0, i)] = entry.substring(i + 1);
    }
    return MissionLog(map);
  }

  List<String> encode() => [for (final e in done.entries) '${e.key}=${e.value}'];
}

class MissionController extends Notifier<MissionLog> {
  static const _keep = 120;

  @override
  MissionLog build() => MissionLog.parse(ref.watch(appPrefsProvider).getStringList(PrefKeys.missionDone));

  Future<void> _save(Map<String, String> map) async {
    final keys = map.keys.toList()..sort();
    final kept = {for (final k in keys.skip(math.max(0, keys.length - _keep))) k: map[k] ?? ''};
    state = MissionLog(kept);
    await ref.read(appPrefsProvider).setStringList(PrefKeys.missionDone, state.encode());
  }

  /// Marks today's mission ([missionId]) as done.
  Future<void> markDone(String missionId) async {
    final key = dateKey(ref.read(effectiveNowProvider));
    if (state.done.containsKey(key)) return;
    await _save({...state.done, key: missionId});
  }

  /// Demo: today's mission is open again.
  Future<void> resetToday() async {
    final key = dateKey(ref.read(effectiveNowProvider));
    await _save({...state.done}..remove(key));
  }

  /// Demo: the five days before today are done (today stays open), so the
  /// streak reads 5 and tapping Done shows 6.
  Future<void> setDemoStreak({int days = 5}) async {
    final now = ref.read(effectiveNowProvider);
    final map = <String, String>{};
    final today = dateKey(now);
    final todayId = state.done[today];
    if (todayId != null) map[today] = todayId;
    for (var i = 1; i <= days; i++) {
      map[dateKey(DateTime(now.year, now.month, now.day - i))] = 'demo';
    }
    await _save(map);
  }
}

final missionLogProvider = NotifierProvider<MissionController, MissionLog>(MissionController.new);

class MissionToday {
  const MissionToday({required this.mission, required this.done, required this.streak});

  final Mission mission;
  final bool done;
  final int streak;
}

/// Today's mission, or null while content loads / if there are no missions.
/// Once done, the mission that was done is kept even if the weather changes.
final missionTodayProvider = Provider<MissionToday?>((ref) {
  final missions = ref.watch(contentProvider).value?.missions ?? const <Mission>[];
  final now = ref.watch(effectiveNowProvider);
  final log = ref.watch(missionLogProvider);
  final doneId = log.done[dateKey(now)];
  final doneMission = doneId == null ? null : missions.where((m) => m.id == doneId).firstOrNull;
  final mission = doneMission ?? pickMission(missions, now, weather: ref.watch(effectiveWeatherProvider));
  if (mission == null) return null;
  return MissionToday(mission: mission, done: doneId != null, streak: computeStreak(log.dates, now));
});

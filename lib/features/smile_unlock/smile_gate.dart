import 'smile_service.dart';

/// Pure unlock logic: unlock when the smile stays >= [threshold] for
/// [hold] continuously. Also tracks "no face for [noFaceTimeout]".
class SmileGate {
  SmileGate({
    required DateTime startedAt,
    this.threshold = 0.7,
    this.hold = const Duration(milliseconds: 500),
    this.noFaceTimeout = const Duration(seconds: 10),
  }) : _lastFaceOrStart = startedAt;

  final double threshold;
  final Duration hold;
  final Duration noFaceTimeout;

  DateTime _lastFaceOrStart;
  DateTime? _aboveSince;

  /// Meter value 0..1: grows with the smile, the last 30 % fill while the
  /// smile is being held.
  double level = 0;

  /// Biggest smile seen (drives the confetti amount).
  double peak = 0;
  bool unlocked = false;

  void feed(SmileReading reading, DateTime at) {
    if (unlocked) return;
    if (!reading.faceFound) {
      _aboveSince = null;
      level = (level * 0.8).clamp(0, 1);
      return;
    }
    _lastFaceOrStart = at;
    final p = reading.smile.clamp(0.0, 1.0);
    if (p > peak) peak = p;
    if (p >= threshold) {
      final since = _aboveSince ??= at;
      final held = at.difference(since);
      final f = (held.inMicroseconds / hold.inMicroseconds).clamp(0.0, 1.0);
      level = 0.7 + 0.3 * f;
      if (held >= hold) {
        unlocked = true;
        level = 1;
      }
    } else {
      _aboveSince = null;
      level = (p / threshold * 0.7).clamp(0, 0.7);
    }
  }

  bool get holding => _aboveSince != null;

  bool noFaceFor(DateTime now) => now.difference(_lastFaceOrStart) >= noFaceTimeout;
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/app_prefs.dart';
import '../../data/providers.dart';

/// First-use helpers for the swipe deck, stored once per install.
class SwipeHints {
  const SwipeHints({this.peekDone = false, this.hintDone = false});

  /// The one-time "peek" wiggle has played.
  final bool peekDone;

  /// The user has swiped (or used the buttons) at least once.
  final bool hintDone;
}

class SwipeHintsController extends Notifier<SwipeHints> {
  AppPrefs get _prefs => ref.read(appPrefsProvider);

  @override
  SwipeHints build() {
    final prefs = ref.watch(appPrefsProvider);
    return SwipeHints(
      peekDone: prefs.getBool(PrefKeys.swipePeekDone) ?? false,
      hintDone: prefs.getBool(PrefKeys.swipeHintDone) ?? false,
    );
  }

  Future<void> markPeekDone() async {
    if (state.peekDone) return;
    state = SwipeHints(peekDone: true, hintDone: state.hintDone);
    await _prefs.setBool(PrefKeys.swipePeekDone, value: true);
  }

  Future<void> markHintDone() async {
    if (state.hintDone) return;
    state = SwipeHints(peekDone: state.peekDone, hintDone: true);
    await _prefs.setBool(PrefKeys.swipeHintDone, value: true);
  }

  /// Demo switch: show the peek and the hint again.
  Future<void> reset() async {
    state = const SwipeHints();
    await _prefs.setBool(PrefKeys.swipePeekDone, value: false);
    await _prefs.setBool(PrefKeys.swipeHintDone, value: false);
  }
}

final swipeHintsProvider = NotifierProvider<SwipeHintsController, SwipeHints>(SwipeHintsController.new);

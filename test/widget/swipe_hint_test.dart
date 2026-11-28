import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/app_prefs.dart';
import 'package:glimga/features/suggestions/swipe_hints.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_harness.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  const hint = 'Swipe or tap the buttons';
  const size = Size(390, 844);

  testWidgets('first use: peek plays once and the hint shows until the first swipe', (tester) async {
    final prefs = AppPrefs.inMemory();
    final container = await pumpGlimga(tester, size: size, prefs: prefs);

    expect(find.text(hint), findsOneWidget);
    // The peek is recorded as done as soon as it starts (once per install).
    expect(container.read(swipeHintsProvider).peekDone, isTrue);
    expect(prefs.getBool(PrefKeys.swipePeekDone), isTrue);

    await tester.tap(find.text("I'll do it!"));
    await tester.pumpAndSettle();
    expect(find.text(hint), findsNothing);
    expect(prefs.getBool(PrefKeys.swipeHintDone), isTrue);
  });

  testWidgets('hint does not come back once the flag is set', (tester) async {
    final prefs = AppPrefs.inMemory();
    await prefs.setBool(PrefKeys.swipeHintDone, value: true);
    await prefs.setBool(PrefKeys.swipePeekDone, value: true);
    await pumpGlimga(tester, size: size, prefs: prefs);
    expect(find.text(hint), findsNothing);
  });

  testWidgets('demo reset shows the hint again', (tester) async {
    final prefs = AppPrefs.inMemory();
    await prefs.setBool(PrefKeys.swipeHintDone, value: true);
    await prefs.setBool(PrefKeys.swipePeekDone, value: true);
    final container = await pumpGlimga(tester, size: size, prefs: prefs);
    await container.read(swipeHintsProvider.notifier).reset();
    await tester.pumpAndSettle();
    expect(find.text(hint), findsOneWidget);
    // Peek replays and marks itself done again.
    expect(container.read(swipeHintsProvider).peekDone, isTrue);
  });
}

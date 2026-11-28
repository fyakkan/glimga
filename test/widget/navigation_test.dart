import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/features/glimmer_walk/walk_screen.dart';
import 'package:glimga/features/settings/me_screen.dart';
import 'package:glimga/features/shell/glimga_nav.dart';
import 'package:glimga/features/smile_unlock/surprise_screen.dart';
import 'package:glimga/features/suggestions/glimmer_log.dart';
import 'package:glimga/features/today/today_screen.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_harness.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Finder visible(Type t) => find.byType(t).hitTestable();

  testWidgets('phone: bottom bar, every tab opens', (tester) async {
    await pumpGlimga(tester, size: const Size(390, 844));
    expect(find.byType(GlimgaBottomBar), findsOneWidget);
    expect(find.byType(GlimgaNavRail), findsNothing);
    expect(visible(TodayScreen), findsWidgets);

    await tester.tap(find.text('Surprise'));
    await tester.pumpAndSettle();
    expect(visible(SurpriseScreen), findsWidgets);

    await tester.tap(find.text('Walk'));
    await tester.pumpAndSettle();
    expect(visible(WalkScreen), findsWidgets);
    expect(find.text('Soon'), findsNWidgets(2));

    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    expect(visible(MeScreen), findsWidgets);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(visible(TodayScreen), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet width: navigation rail instead of the bottom bar', (tester) async {
    await pumpGlimga(tester, size: const Size(1280, 800));
    expect(find.byType(GlimgaNavRail), findsOneWidget);
    expect(find.byType(GlimgaBottomBar), findsNothing);
    // The rail spans the full height of the screen.
    expect(tester.getSize(find.byType(GlimgaNavRail)).height, 800);
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    expect(visible(MeScreen), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet portrait also gets the rail', (tester) async {
    await pumpGlimga(tester, size: const Size(800, 1280));
    expect(find.byType(GlimgaNavRail), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tab state is kept when switching tabs (scroll position)', (tester) async {
    await pumpGlimga(tester, size: const Size(390, 844));
    final todayScroll = find.descendant(of: find.byType(TodayScreen), matching: find.byType(Scrollable)).first;
    await tester.drag(todayScroll, const Offset(0, -400));
    await tester.pumpAndSettle();
    final before = tester.state<ScrollableState>(todayScroll).position.pixels;
    expect(before, greaterThan(100));

    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(tester.state<ScrollableState>(todayScroll).position.pixels, before);
  });

  testWidgets('German tab labels fit at 1.3x text on a 360 dp phone', (tester) async {
    await pumpGlimga(tester, size: const Size(360, 740), textScale: 1.3, language: AppLanguage.de);
    for (final label in ['Heute', 'Lächeln', 'Bummel', 'Ich']) {
      expect(find.text(label), findsOneWidget, reason: label);
      // On-screen size (after any shrink-to-fit): line height is 1.3x the
      // font size, so the effective font size must stay >= 14.
      final effectiveFont = tester.getRect(find.text(label)).height / 1.3;
      expect(effectiveFont, greaterThanOrEqualTo(14), reason: label);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets("Me tab counts real \"I'll do it\" taps this week", (tester) async {
    final container = await pumpGlimga(tester, size: const Size(390, 844));
    expect(container.read(glimmersThisWeekProvider), 0);
    await tester.tap(find.text("I'll do it!"));
    await tester.pumpAndSettle();
    expect(container.read(glimmersThisWeekProvider), 1);
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    expect(find.text('You did 1 glimmer this week'), findsOneWidget);
  });

  test('countThisWeek counts from Monday 00:00', () {
    final now = DateTime(2026, 11, 28, 13); // Saturday
    final log = [
      DateTime(2026, 11, 22, 23, 59), // Sunday before: not this week
      DateTime(2026, 11, 23, 0, 1), // Monday
      DateTime(2026, 11, 27, 18),
      DateTime(2026, 11, 28, 12),
    ];
    expect(countThisWeek(log, now), 3);
    expect(countThisWeek(const [], now), 0);
  });
}

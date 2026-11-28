import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/features/shell/glimga_nav.dart';
import 'package:glimga/features/today/today_screen.dart';
import 'package:glimga/features/today/widgets/weather_header.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_harness.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  for (final size in const [Size(800, 1280), Size(1280, 800)]) {
    testWidgets('page content starts right of the rail at $size', (tester) async {
      await pumpGlimga(tester, size: size);
      final railRight = tester.getTopRight(find.byType(GlimgaNavRail)).dx;
      final todayLeft = tester.getTopLeft(find.byType(TodayScreen)).dx;
      final greetingLeft = tester.getTopLeft(find.byType(WeatherHeader)).dx;
      expect(todayLeft, greaterThanOrEqualTo(railRight));
      expect(greetingLeft, greaterThan(railRight));
      // No logo or wordmark in the rail or the top bar any more.
      expect(find.text('Glimga'), findsNothing);
    });
  }

  // Regression: on a device cold start the first frames are 0x0; the pages
  // used to end up under the rail after switching to the rail layout.
  testWidgets('cold start: 0x0 first frame, then tablet size', (tester) async {
    await pumpGlimga(tester, size: const Size(0, 0));
    tester.view.physicalSize = const Size(800, 1248);
    await tester.pumpAndSettle();
    final railRight = tester.getTopRight(find.byType(GlimgaNavRail)).dx;
    final todayLeft = tester.getTopLeft(find.byType(TodayScreen)).dx;
    expect(todayLeft, greaterThanOrEqualTo(railRight));
  });
}

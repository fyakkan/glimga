import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/core/widgets/glimga_pressable.dart';
import 'package:glimga/theme/glimga_theme.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('scroll behaviour: bouncing physics and no overscroll indicator on Android', (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildGlimgaTheme(),
        scrollBehavior: const GlimgaScrollBehavior(),
        home: Builder(
          builder: (context) {
            ctx = context;
            return ListView(children: const [SizedBox(height: 2000)]);
          },
        ),
      ),
    );
    final physics = ScrollConfiguration.of(ctx).getScrollPhysics(ctx);
    expect(physics, isA<BouncingScrollPhysics>());
    expect(find.byType(StretchingOverscrollIndicator), findsNothing);
    expect(find.byType(GlowingOverscrollIndicator), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  test('theme: no splash, no highlight, iOS page transitions on Android', () {
    final theme = buildGlimgaTheme();
    expect(theme.splashFactory, NoSplash.splashFactory);
    expect(theme.highlightColor, Colors.transparent);
    expect(theme.hoverColor, Colors.transparent);
    expect(
      theme.pageTransitionsTheme.builders[TargetPlatform.android],
      isA<CupertinoPageTransitionsBuilder>(),
    );
    expect(theme.platform, isNot(TargetPlatform.iOS), reason: 'platform is not faked globally');
  });

  testWidgets('GlimgaPressable dims to 0.6 while pressed and restores after', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: GlimgaPressable(onTap: () => taps++, child: const SizedBox(width: 100, height: 60)),
        ),
      ),
    );
    double opacity() => tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;

    expect(opacity(), 1.0);
    final gesture = await tester.startGesture(tester.getCenter(find.byType(GlimgaPressable)));
    await tester.pump(GlimgaMotion.press);
    expect(opacity(), GlimgaMotion.pressedOpacity);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(opacity(), 1.0);
    expect(taps, 1);
  });

  testWidgets('GlimgaPressable guarantees a 48 dp tap target', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: GlimgaPressable(onTap: () {}, child: const SizedBox(width: 10, height: 10))),
      ),
    );
    final size = tester.getSize(find.byType(GlimgaPressable));
    expect(size.width, greaterThanOrEqualTo(GlimgaSize.minTap));
    expect(size.height, greaterThanOrEqualTo(GlimgaSize.minTap));
  });
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/app_prefs.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/data/providers.dart';
import 'package:glimga/features/seasonal/christmas_theme.dart';
import 'package:glimga/features/suggestions/suggestions_controller.dart';
import 'package:glimga/theme/glimga_theme.dart';

import '../app_harness.dart';

/// WCAG relative luminance (sRGB).
double _lum(Color c) {
  double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double _contrast(Color a, Color b) {
  final la = _lum(a), lb = _lum(b);
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

void main() {
  test('theme is on from 20 Nov to 6 Jan, off outside', () {
    expect(isChristmasThemeDate(DateTime(2026, 11, 19, 23, 59)), isFalse);
    expect(isChristmasThemeDate(DateTime(2026, 11, 20)), isTrue);
    expect(isChristmasThemeDate(DateTime(2026, 12, 24)), isTrue);
    expect(isChristmasThemeDate(DateTime(2027, 1, 6, 23)), isTrue);
    expect(isChristmasThemeDate(DateTime(2027, 1, 7)), isFalse);
    expect(isChristmasThemeDate(DateTime(2026, 7, 18)), isFalse);
  });

  test('demo switch: auto follows the date, on/off override it', () {
    ProviderContainer at(DateTime now) {
      final c = ProviderContainer(overrides: [
        appPrefsProvider.overrideWithValue(AppPrefs.inMemory()),
        clockProvider.overrideWithValue(() => now),
      ]);
      addTearDown(c.dispose);
      return c;
    }

    final summer = at(DateTime(2026, 7, 18));
    expect(summer.read(christmasThemeProvider), isFalse);
    summer.read(demoProvider.notifier).setTheme(ThemePreset.christmasOn);
    expect(summer.read(christmasThemeProvider), isTrue);

    final advent = at(DateTime(2026, 12, 3));
    expect(advent.read(christmasThemeProvider), isTrue);
    advent.read(demoProvider.notifier).setTheme(ThemePreset.christmasOff);
    expect(advent.read(christmasThemeProvider), isFalse);
    // The look alone does not turn on the demo banner; reset goes back to auto.
    expect(advent.read(demoProvider).isActive, isFalse);
    advent.read(demoProvider.notifier).reset();
    expect(advent.read(christmasThemeProvider), isTrue);
  });

  test('trees are pale enough: every text colour keeps AA on top of them', () {
    final behindText = Color.alphaBlend(
      GlimgaColors.teal.withValues(alpha: GlimgaChristmas.treeOpacity),
      GlimgaColors.background,
    );
    expect(_contrast(GlimgaColors.ink, behindText), greaterThan(4.5));
    expect(_contrast(GlimgaColors.inkSoft, behindText), greaterThan(4.5));
    expect(_contrast(GlimgaColors.teal, behindText), greaterThan(3));
  });

  Future<void> reduceMotion(WidgetTester tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  testWidgets('on: lights, trees and baubles behind content, never taking taps', (tester) async {
    await reduceMotion(tester);
    final container = await pumpGlimga(tester, size: const Size(390, 844), christmas: true);
    final backdrop = find.byKey(const Key('christmas-backdrop'));
    expect(backdrop, findsOneWidget);
    expect(find.byKey(const Key('christmas-nav-lights')), findsOneWidget);
    expect(find.ancestor(of: backdrop, matching: find.byType(IgnorePointer)), findsWidgets);
    // Buttons on top still work.
    final first = container.read(suggestionsProvider).value?.suggestions.first.id;
    await tester.tap(find.text("I'll do it!"));
    await tester.pumpAndSettle();
    expect(container.read(savedProvider), contains(first));
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('christmas-backdrop')), findsOneWidget);
  });

  testWidgets('reduce motion: the lights do not animate (the app settles)', (tester) async {
    await reduceMotion(tester);
    await pumpGlimga(tester, size: const Size(390, 844), christmas: true);
    // pumpAndSettle in pumpGlimga returned, so no endless twinkle is running.
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('off: no decoration at all', (tester) async {
    await pumpGlimga(tester, size: const Size(390, 844));
    expect(find.byKey(const Key('christmas-backdrop')), findsNothing);
    expect(find.byKey(const Key('christmas-nav-lights')), findsNothing);
  });

  for (final (name, size, scale, lang) in [
    ('small phone, German, 1.3x', const Size(360, 740), 1.3, AppLanguage.de),
    ('tablet landscape', const Size(1280, 800), 1.0, AppLanguage.en),
  ]) {
    testWidgets('on, $name: buttons visible, no overflow', (tester) async {
      await reduceMotion(tester);
      await pumpGlimga(tester, size: size, textScale: scale, language: lang, christmas: true);
      final ok = lang == AppLanguage.de ? 'Mach ich!' : "I'll do it!";
      expect(find.text(ok).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

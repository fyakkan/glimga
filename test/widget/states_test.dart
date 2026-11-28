import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/app_prefs.dart';
import 'package:glimga/data/content_repository.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../app_harness.dart';

/// Loading, empty and error states: skeletons, never a lone spinner, never
/// a blank screen.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Finder key(String k) => find.byKey(Key(k));

  testWidgets('first load: skeletons for weather, deck, mission and news (no spinner)', (tester) async {
    final never = Completer<ContentBundle>();
    final noWeather = Completer<http.Response>();
    await pumpGlimga(
      tester,
      size: const Size(390, 844),
      loadContent: () => never.future,
      weatherClient: MockClient((_) => noWeather.future),
      settle: false,
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(key('weather-loading'), findsOneWidget);
    expect(key('deck-loading'), findsOneWidget);
    expect(key('mission-loading'), findsOneWidget);
    await tester.scrollUntilVisible(key('news-loading'), 300, scrollable: find.byType(Scrollable).first);
    expect(key('news-loading'), findsOneWidget);
    expect(find.byType(CupertinoActivityIndicator), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    // Let the weather timeout fallback run so no timer is left pending.
    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('content error on Today: deck offers Try again, never blank', (tester) async {
    await pumpGlimga(tester, size: const Size(390, 844), loadContent: () => Future.error(StateError('x')));
    expect(find.text('Try again'), findsWidgets);
    expect(key('mission-loading'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  group('Surprise tab (unlocked)', () {
    Future<AppPrefs> unlocked() async {
      final prefs = AppPrefs.inMemory();
      await prefs.setString(PrefKeys.smileUnlockedDate, '2026-11-28');
      return prefs;
    }

    testWidgets('loading: secret skeleton', (tester) async {
      final never = Completer<ContentBundle>();
      await pumpGlimga(
        tester,
        size: const Size(390, 844),
        prefs: await unlocked(),
        loadContent: () => never.future,
        settle: false,
      );
      await tester.tap(find.text('Surprise'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(key('secret-loading'), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
    });

    testWidgets('error: calm message with Try again for the secret', (tester) async {
      await pumpGlimga(
        tester,
        size: const Size(390, 844),
        prefs: await unlocked(),
        loadContent: () => Future.error(StateError('x')),
      );
      await tester.tap(find.text('Surprise'));
      await tester.pumpAndSettle();
      expect(key('content-error'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('empty content: friendly empty secret, and empty bingo on Today', (tester) async {
      await pumpGlimga(tester, size: const Size(390, 844), prefs: await unlocked(), content: const ContentBundle());
      await tester.scrollUntilVisible(find.text('No bingo today.'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('No bingo today.'), findsOneWidget);
      await tester.tap(find.text('Surprise'));
      await tester.pumpAndSettle();
      expect(find.text('No secret today'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Me: saved ideas show a skeleton while titles load', (tester) async {
    final prefs = AppPrefs.inMemory();
    await prefs.setStringList(PrefKeys.savedSuggestions, ['monopteros']);
    final never = Completer<ContentBundle>();
    await pumpGlimga(tester, size: const Size(390, 844), prefs: prefs, loadContent: () => never.future, settle: false);
    await tester.tap(find.text('Me'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(key('me-saved'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(key('saved-loading'), findsOneWidget);
    await tester.pump(const Duration(seconds: 16));
  });
}

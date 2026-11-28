import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/app_prefs.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/features/smile_unlock/smile_service.dart';
import 'package:glimga/features/smile_unlock/surprise_state.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_harness.dart';

/// Camera + detector stand-in: no real camera, readings pushed by the test.
class FakeSmileService implements SmileService {
  FakeSmileService({this.result = SmileStartResult.started, this.throwOnStart = false});

  final SmileStartResult result;
  final bool throwOnStart;
  void Function(SmileReading reading)? emit;
  bool stopped = false;

  @override
  Future<SmileStartResult> start(void Function(SmileReading reading) onReading) async {
    if (throwOnStart) throw StateError('camera exploded');
    emit = onReading;
    return result;
  }

  @override
  Widget buildPreview() => const ColoredBox(color: Color(0xFF000000));

  @override
  Future<void> stop() async => stopped = true;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  const size = Size(390, 844);
  late List<FakeSmileService> created;

  Future<AppPrefs> openSurprise(WidgetTester tester, FakeSmileService Function() make) async {
    // Reduce motion: skips confetti/peek animations so the tests settle.
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    created = [];
    final prefs = AppPrefs.inMemory();
    await pumpGlimga(
      tester,
      size: size,
      prefs: prefs,
      overrides: [
        smileServiceFactoryProvider.overrideWithValue(() {
          final f = make();
          created.add(f);
          return f;
        }),
      ],
    );
    await tester.tap(find.text('Surprise'));
    await tester.pumpAndSettle();
    return prefs;
  }

  Finder skip() => find.text('Skip').hitTestable();

  testWidgets('Skip is visible from the first frame and unlocks the day', (tester) async {
    final prefs = await openSurprise(tester, FakeSmileService.new);
    expect(find.text('Nothing is saved or sent. Your smile stays on this phone.'), findsOneWidget);
    expect(skip(), findsOneWidget);
    await tester.tap(skip());
    await tester.pumpAndSettle();
    expect(find.text('Munich secret of the day'), findsOneWidget);
    expect(find.byKey(const Key('secret-map')), findsOneWidget);
    // Event and Bingo are no longer on this tab.
    expect(find.text('Event of the day'), findsNothing);
    expect(find.text('Bingo of the day'), findsNothing);
    expect(prefs.getString(PrefKeys.smileUnlockedDate), '2026-11-28');
  });

  testWidgets('permission denied: clear message and Skip still works', (tester) async {
    await openSurprise(tester, () => FakeSmileService(result: SmileStartResult.permissionDenied));
    await tester.tap(find.text('Start camera'));
    await tester.pumpAndSettle();
    expect(find.text('No camera permission – no problem, just skip.'), findsOneWidget);
    expect(created.single.stopped, isTrue);
    // "Try again" starts a fresh session (e.g. after allowing in settings).
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(created, hasLength(2));
    await tester.tap(skip());
    await tester.pumpAndSettle();
    expect(find.text('Munich secret of the day'), findsOneWidget);
  });

  testWidgets('camera that throws: error message, Skip path, no crash', (tester) async {
    await openSurprise(tester, () => FakeSmileService(throwOnStart: true));
    await tester.tap(find.text('Start camera'));
    await tester.pumpAndSettle();
    expect(find.text('The camera is having trouble. Just skip.'), findsOneWidget);
    expect(skip(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no front camera: message and Skip', (tester) async {
    await openSurprise(tester, () => FakeSmileService(result: SmileStartResult.noFrontCamera));
    await tester.tap(find.text('Start camera'));
    await tester.pumpAndSettle();
    expect(find.text('No front camera found. Just skip.'), findsOneWidget);
    expect(skip(), findsOneWidget);
  });

  testWidgets('smile >= 0.7 held for 0.5 s unlocks; shorter does not', (tester) async {
    await openSurprise(tester, FakeSmileService.new);
    await tester.tap(find.text('Start camera'));
    await tester.pumpAndSettle();
    final cam = created.single;
    expect(find.text('Look at the camera and smile!'), findsOneWidget);

    // A short smile that drops below the threshold does not unlock.
    cam.emit?.call(const SmileReading(faceFound: true, smile: 0.9));
    await tester.pump(const Duration(milliseconds: 300));
    cam.emit?.call(const SmileReading(faceFound: true, smile: 0.3));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Munich secret of the day'), findsNothing);

    // Held continuously for >= 0.5 s: unlocks and releases the camera.
    cam.emit?.call(const SmileReading(faceFound: true, smile: 0.85));
    await tester.pump(const Duration(milliseconds: 300));
    cam.emit?.call(const SmileReading(faceFound: true, smile: 0.9));
    await tester.pump(const Duration(milliseconds: 300));
    cam.emit?.call(const SmileReading(faceFound: true, smile: 0.95));
    await tester.pumpAndSettle();
    expect(find.text('Munich secret of the day'), findsOneWidget);
    expect(cam.stopped, isTrue);
  });

  testWidgets('no face for 10 s shows the skip hint', (tester) async {
    await openSurprise(tester, FakeSmileService.new);
    await tester.tap(find.text('Start camera'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 11));
    expect(find.textContaining("can't see a face"), findsOneWidget);
    await tester.tap(skip());
    await tester.pumpAndSettle();
  });

  testWidgets('switching tabs releases the camera; reopening starts a new session', (tester) async {
    await openSurprise(tester, FakeSmileService.new);
    await tester.tap(find.text('Start camera'));
    await tester.pumpAndSettle();
    expect(created, hasLength(1));

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(created.first.stopped, isTrue);

    await tester.tap(find.text('Surprise'));
    await tester.pumpAndSettle();
    expect(find.text('Start camera'), findsOneWidget);
    await tester.tap(find.text('Start camera'));
    await tester.pumpAndSettle();
    expect(created, hasLength(2));
    expect(created.last.stopped, isFalse);
    await tester.tap(skip());
    await tester.pumpAndSettle();
    expect(created.last.stopped, isTrue);
  });

  testWidgets('bingo is on Today (no unlock needed); taps are stored per date', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final prefs = AppPrefs.inMemory();
    final container = await pumpGlimga(tester, size: size, prefs: prefs);
    final first = container.read(bingoCardProvider).first;
    await tester.scrollUntilVisible(find.text(first.text.en), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(first.text.en));
    await tester.pumpAndSettle();
    expect(prefs.getStringList('${PrefKeys.bingoCheckedPrefix}2026-11-28'), contains(first.id));
    expect(find.text('1 of 9 spotted'), findsOneWidget);
  });

  testWidgets('permission dialog (app inactive) does not cancel the start', (tester) async {
    await openSurprise(tester, () => FakeSmileService(result: SmileStartResult.permissionDenied));
    await tester.tap(find.text('Start camera'));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('No camera permission – no problem, just skip.'), findsOneWidget);
  });

  testWidgets('backgrounding the app releases the camera', (tester) async {
    await openSurprise(tester, FakeSmileService.new);
    await tester.tap(find.text('Start camera'));
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();
    expect(created.single.stopped, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Start camera'), findsOneWidget);
  });

  testWidgets('German secret on a 360 dp phone at 1.3x text: no layout errors', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpGlimga(
      tester,
      size: const Size(360, 740),
      textScale: 1.3,
      language: AppLanguage.de,
      overrides: [smileServiceFactoryProvider.overrideWithValue(FakeSmileService.new)],
    );
    await tester.tap(find.text('Lächeln'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Überspringen').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Münchner Geheimnis des Tages'), findsOneWidget);
    await tester.drag(find.byType(SingleChildScrollView).hitTestable().first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}


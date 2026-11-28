import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/core/widgets/place_photo.dart';
import 'package:glimga/data/content_repository.dart';
import 'package:glimga/data/models/place.dart';
import 'package:glimga/theme/glimga_icons.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_harness.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  const photo = PlacePhoto(
    imageAsset: 'assets/images/places/monopteros.jpg',
    author: 'Jane Doe',
    licence: 'CC BY-SA 4.0',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:X.jpg',
  );

  Future<void> pumpPhoto(WidgetTester tester, PlacePhoto p, ImageProvider Function(String) images) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [photoImageProvider.overrideWithValue(images)],
        child: MaterialApp(
          home: Scaffold(
            body: PlacePhotoView(photo: p, fallbackIcon: GlimgaIcons.outdoor, height: 160),
          ),
        ),
      ),
    );
  }

  group('PlacePhoto.fromJson', () {
    test('valid Wikimedia photo is kept', () {
      final p = PlacePhoto.fromJson({
        'image_asset': photo.imageAsset,
        'author': 'Jane Doe',
        'licence': 'CC BY-SA 4.0',
        'source_url': photo.sourceUrl,
      });
      expect(p.isEmpty, isFalse);
      expect(p.author, 'Jane Doe');
    });

    test('anything off gives no photo (never a broken image)', () {
      expect(PlacePhoto.fromJson(null).isEmpty, isTrue);
      expect(PlacePhoto.fromJson('x').isEmpty, isTrue);
      expect(PlacePhoto.fromJson({'image_asset': ''}).isEmpty, isTrue);
      // Old network format is no longer accepted (photos are bundled).
      expect(
        PlacePhoto.fromJson({
          'image_url': 'https://upload.wikimedia.org/a.jpg',
          'author': 'A',
          'licence': 'CC0',
          'source_url': photo.sourceUrl,
        }).isEmpty,
        isTrue,
      );
      // Not a bundled place photo path.
      expect(
        PlacePhoto.fromJson({
          'image_asset': 'https://example.com/a.jpg',
          'author': 'A',
          'licence': 'CC0',
          'source_url': photo.sourceUrl,
        }).isEmpty,
        isTrue,
      );
      // No author: attribution impossible.
      expect(
        PlacePhoto.fromJson({
          'image_asset': photo.imageAsset,
          'author': '',
          'licence': 'CC0',
          'source_url': photo.sourceUrl,
        }).isEmpty,
        isTrue,
      );
      // Path escaping the photo folder.
      expect(
        PlacePhoto.fromJson({
          'image_asset': 'assets/images/places/../../data/x.jpg',
          'author': 'A',
          'licence': 'CC0',
          'source_url': photo.sourceUrl,
        }).isEmpty,
        isTrue,
      );
      // Source page not on Commons.
      expect(
        PlacePhoto.fromJson({
          'image_asset': photo.imageAsset,
          'author': 'A',
          'licence': 'CC0',
          'source_url': 'https://example.com/File:X.jpg',
        }).isEmpty,
        isTrue,
      );
    });

    test('shipped places: every stored photo has full attribution', () {
      final places = realContent().places;
      final withPhoto = places.where((p) => !p.photo.isEmpty).toList();
      expect(withPhoto.length, greaterThan(20));
      for (final p in withPhoto) {
        expect(p.photo.author, isNotEmpty, reason: p.id);
        expect(p.photo.licence, isNot(contains('NC')), reason: p.id);
        expect(p.photo.licence, isNot(contains('ND')), reason: p.id);
        expect(p.photo.sourceUrl, startsWith('https://commons.wikimedia.org/'), reason: p.id);
      }
    });

    test('shipped places: every image_asset exists, is a small JPEG, and is bundled', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('- assets/images/places/'));
      final withPhoto = realContent().places.where((p) => !p.photo.isEmpty).toList();
      var total = 0;
      for (final p in withPhoto) {
        final f = File(p.photo.imageAsset);
        expect(f.existsSync(), isTrue, reason: '${p.id}: ${p.photo.imageAsset}');
        final bytes = f.readAsBytesSync();
        expect(bytes.take(2), [0xFF, 0xD8], reason: '${p.id} is not a JPEG');
        expect(bytes.length, lessThan(400 * 1024), reason: '${p.id} too big');
        total += bytes.length;
      }
      expect(total, lessThan(5 * 1024 * 1024), reason: 'bundled photos should stay under ~5 MB');
    });
  });

  group('PlacePhotoView', () {
    testWidgets('empty URL: drawn fallback, no image', (tester) async {
      await pumpPhoto(tester, PlacePhoto.none, (_) => MemoryImage(transparentPng));
      expect(find.byKey(const Key('photo-fallback')), findsOneWidget);
      expect(find.byKey(const Key('photo-image')), findsNothing);
    });

    testWidgets('load error: drawn fallback instead of a broken image', (tester) async {
      await pumpPhoto(tester, photo, (_) => MemoryImage(Uint8List(4)));
      // Decoding happens outside the fake clock.
      for (var i = 0; i < 20 && find.byKey(const Key('photo-fallback')).evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
      expect(find.byKey(const Key('photo-fallback')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('fades in, then shows the image (no fallback)', (tester) async {
      await pumpPhoto(tester, photo, (_) => MemoryImage(transparentPng));
      expect(find.byKey(const Key('photo-fade')), findsOneWidget);
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      final fade = tester.widget<AnimatedOpacity>(find.byKey(const Key('photo-fade')));
      expect(fade.opacity, 1);
      expect(find.byKey(const Key('photo-fallback')), findsNothing);
    });

    testWidgets('missing asset: drawn fallback, no exception', (tester) async {
      const missing = PlacePhoto(
        imageAsset: 'assets/images/places/does-not-exist.jpg',
        author: 'A',
        licence: 'CC0',
        sourceUrl: 'https://commons.wikimedia.org/wiki/File:X.jpg',
      );
      await pumpPhoto(tester, missing, AssetImage.new);
      for (var i = 0; i < 20 && find.byKey(const Key('photo-fallback')).evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
      expect(find.byKey(const Key('photo-fallback')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('real bundled asset decodes and shows', (tester) async {
      await pumpPhoto(tester, photo, AssetImage.new);
      for (var i = 0; i < 40; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      final fade = tester.widget<AnimatedOpacity>(find.byKey(const Key('photo-fade')));
      expect(fade.opacity, 1);
      expect(find.byKey(const Key('photo-fallback')), findsNothing);
    });
  });

  testWidgets('card shows the photo band; More info shows the attribution', (tester) async {
    // Places only (events have no photos), so the top card is a place.
    await pumpGlimga(tester, size: const Size(390, 844), content: ContentBundle(places: realContent().places));
    expect(find.byKey(const Key('photo-image')).hitTestable(), findsWidgets);
    // Buttons stay visible without scrolling.
    expect(find.text("I'll do it!").hitTestable(), findsOneWidget);
    expect(find.text('Next').hitTestable(), findsOneWidget);

    await tester.tap(find.text('More info').hitTestable().first);
    await tester.pumpAndSettle();
    final attribution = find.byKey(const Key('photo-attribution'));
    expect(attribution, findsOneWidget);
    expect(find.textContaining('Wikimedia Commons'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^Photo: .+, .+, Wikimedia Commons$')), findsOneWidget);
  });
}

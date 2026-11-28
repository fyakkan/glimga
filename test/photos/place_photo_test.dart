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
    imageUrl: 'https://upload.wikimedia.org/wikipedia/commons/thumb/a/ab/X.jpg/960px-X.jpg',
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
        'image_url': photo.imageUrl,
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
      expect(PlacePhoto.fromJson({'image_url': ''}).isEmpty, isTrue);
      // Not a Wikimedia host.
      expect(
        PlacePhoto.fromJson({
          'image_url': 'https://example.com/a.jpg',
          'author': 'A',
          'licence': 'CC0',
          'source_url': photo.sourceUrl,
        }).isEmpty,
        isTrue,
      );
      // No author: attribution impossible.
      expect(
        PlacePhoto.fromJson({
          'image_url': photo.imageUrl,
          'author': '',
          'licence': 'CC0',
          'source_url': photo.sourceUrl,
        }).isEmpty,
        isTrue,
      );
      // http, not https.
      expect(
        PlacePhoto.fromJson({
          'image_url': 'http://upload.wikimedia.org/a.jpg',
          'author': 'A',
          'licence': 'CC0',
          'source_url': photo.sourceUrl,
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

    testWidgets('while loading: skeleton, then the image', (tester) async {
      await pumpPhoto(tester, photo, (_) => MemoryImage(transparentPng));
      expect(find.byKey(const Key('photo-loading')), findsOneWidget);
      for (var i = 0; i < 20 && find.byKey(const Key('photo-loading')).evaluate().isNotEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
      expect(find.byKey(const Key('photo-loading')), findsNothing);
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

    await tester.tap(find.text('More info').first);
    await tester.pumpAndSettle();
    final attribution = find.byKey(const Key('photo-attribution'));
    expect(attribution, findsOneWidget);
    expect(find.textContaining('Wikimedia Commons'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^Photo: .+, .+, Wikimedia Commons$')), findsOneWidget);
  });
}

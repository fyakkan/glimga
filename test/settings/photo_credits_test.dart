import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/features/settings/photo_credits_page.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_harness.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Set<String> bundledJpgs() => {
        for (final dir in ['places', 'events', 'fallback'])
          for (final f in Directory('assets/images/$dir').listSync().whereType<File>())
            if (f.path.endsWith('.jpg')) f.path.replaceAll(r'\', '/'),
      };

  test('every bundled photo has a credit with author, licence and Commons source', () {
    final credits = allPhotoCredits(realContent(), AppLanguage.en);
    final listed = {for (final c in credits) c.photo.imageAsset};
    expect(listed, containsAll(bundledJpgs()), reason: 'a bundled photo is missing from Photo credits');
    expect(credits.length, listed.length, reason: 'each photo once');
    for (final c in credits) {
      expect(c.photo.author, isNotEmpty, reason: c.photo.imageAsset);
      expect(c.photo.licence, isNotEmpty, reason: c.photo.imageAsset);
      expect(c.photo.sourceUrl, startsWith('https://commons.wikimedia.org/'), reason: c.photo.imageAsset);
    }
  });

  testWidgets('Photo credits page opens from Me and lists the photos', (tester) async {
    await pumpGlimga(tester, size: const Size(390, 844));
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    final link = find.text('Photo credits');
    await tester.ensureVisible(link);
    await tester.pumpAndSettle();
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.byType(PhotoCreditsPage), findsOneWidget);
    expect(find.textContaining('Wikimedia Commons'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

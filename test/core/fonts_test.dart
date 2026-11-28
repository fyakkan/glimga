import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/theme/glimga_theme.dart';

void main() {
  test('large titles use the bundled serif, everything else the platform font', () {
    for (final s in [GlimgaText.display, GlimgaText.headline, GlimgaText.title, GlimgaText.photoTitle, GlimgaText.cardTitle]) {
      expect(s.fontFamily, GlimgaText.serif);
    }
    for (final s in [GlimgaText.body, GlimgaText.bodyLarge, GlimgaText.label, GlimgaText.meta, GlimgaText.navTitle, GlimgaText.photoMeta]) {
      expect(s.fontFamily, isNull, reason: 'system font: Roboto / SF Pro');
    }
    expect(buildGlimgaTheme().textTheme.bodyMedium?.fontFamily, isNot(GlimgaText.serif));
  });

  test('only the used Fraunces weights are bundled, with the OFL; no Figtree, no runtime fetching', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, isNot(contains('google_fonts')));
    expect(Directory('assets/google_fonts').existsSync(), isFalse);
    final files = Directory('assets/fonts').listSync().map((f) => f.uri.pathSegments.last).toSet();
    expect(files, {'Fraunces-SemiBold.ttf', 'Fraunces-Bold.ttf', 'OFL.txt'});
    final used = {
      for (final s in [GlimgaText.display, GlimgaText.headline, GlimgaText.title, GlimgaText.photoTitle, GlimgaText.cardTitle])
        s.fontWeight,
    };
    expect(used, {FontWeight.w600, FontWeight.w700});
  });
}

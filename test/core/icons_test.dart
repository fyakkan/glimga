import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/theme/glimga_icons.dart';

import '../app_harness.dart';

void main() {
  test('one icon set: Phosphor only, no Material Symbols', () {
    expect(File('pubspec.yaml').readAsStringSync(), isNot(contains('material_symbols_icons')));
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final src = f.readAsStringSync();
      expect(src.contains('Symbols.') || RegExp(r'[^A-Za-z]Icons\.').hasMatch(src), isFalse, reason: f.path);
    }
    expect(GlimgaIcons.tabToday.fontFamily, 'PhosphorRegular');
    expect(GlimgaIcons.tabTodaySelected.fontFamily, 'PhosphorFill');
  });

  testWidgets('bottom bar: fill icon for the selected tab, regular for the others', (tester) async {
    await pumpGlimga(tester, size: const Size(390, 844));
    expect(find.byIcon(GlimgaIcons.tabTodaySelected), findsOneWidget);
    expect(find.byIcon(GlimgaIcons.tabWalk), findsOneWidget);
    await tester.tap(find.text('Walk'));
    await tester.pumpAndSettle();
    expect(find.byIcon(GlimgaIcons.tabWalkSelected), findsOneWidget);
    expect(find.byIcon(GlimgaIcons.tabToday), findsOneWidget);
  });
}

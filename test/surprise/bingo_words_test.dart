import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/data/models/common.dart';
import 'package:glimga/theme/glimga_theme.dart';

import '../app_harness.dart';

/// On the smallest phone (360 dp) at 1.3x text, every single word of every
/// bingo tile fits on one line (at the tile's 80 % shrink floor), so no word
/// is ever broken in the middle. Measured with real Roboto
/// (flutter_test_config.dart).
void main() {
  test('bingo words never break mid-word at 360 dp, 1.3x, DE and EN', () {
    // Same maths as BingoCardView: content 360 - 2*16 gutter, 3 tiles, 8 gaps,
    // tile padding + border on both sides.
    const tileWidth = (360 - 2 * 16 - 2 * GlimgaSpace.sm) / 3;
    const textWidth = tileWidth - 2 * (GlimgaSpace.xs + GlimgaSize.controlBorder);
    // Roboto: what Android renders (SF Pro on iOS is about as wide).
    final style = GlimgaText.body.copyWith(fontFamily: 'Roboto', fontWeight: FontWeight.w600, height: 1.25);
    final tooLong = <String>[];
    for (final item in realContent().bingoItems) {
      for (final lang in AppLanguage.values) {
        for (final word in item.text.resolve(lang).split(RegExp(r'\s+'))) {
          final painter = TextPainter(
            text: TextSpan(text: word, style: style.copyWith(fontSize: (style.fontSize ?? 16) * 0.8)),
            textDirection: TextDirection.ltr,
            textScaler: const TextScaler.linear(1.3),
          )..layout();
          // A hyphenated word may wrap after its hyphen.
          final parts = word.split('-');
          var widest = 0.0;
          for (final (i, part) in parts.indexed) {
            final p = TextPainter(
              text: TextSpan(text: i < parts.length - 1 ? '$part-' : part, style: style.copyWith(fontSize: (style.fontSize ?? 16) * 0.8)),
              textDirection: TextDirection.ltr,
              textScaler: const TextScaler.linear(1.3),
            )..layout();
            if (p.width > widest) widest = p.width;
            p.dispose();
          }
          if (widest > textWidth) tooLong.add('${lang.name}: $word (${widest.toStringAsFixed(0)} > ${textWidth.toStringAsFixed(0)})');
          painter.dispose();
        }
      }
    }
    expect(tooLong, isEmpty);
  });
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// "No emoji anywhere in the app or data." Scans every text file in lib/
/// (including lib/l10n) and assets/ and fails on any emoji code point.
void main() {
  // Ranges written as escapes so this file itself stays emoji-free.
  final emoji = RegExp(
    '[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{1F000}-\u{1F2FF}\u{FE0F}\u{200D}]',
    unicode: true,
  );
  const textExtensions = {'.dart', '.json', '.arb', '.txt', '.md', '.yaml', '.xml'};

  Iterable<File> textFiles(String dir) => Directory(dir)
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => textExtensions.any(f.path.endsWith));

  test('regex catches emoji (sanity check)', () {
    expect(emoji.hasMatch('Servus \u{1F44B}'), isTrue);
    expect(emoji.hasMatch('sunny \u{2600}\u{FE0F}'), isTrue);
    expect(emoji.hasMatch('Grüß Gott, 4 °C → €'), isFalse);
  });

  for (final dir in ['lib', 'assets']) {
    test('no emoji in $dir/', () {
      final hits = <String>[];
      for (final file in textFiles(dir)) {
        final lines = file.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final match = emoji.firstMatch(lines[i]);
          if (match != null) {
            final cp = match.group(0)?.runes.first.toRadixString(16).toUpperCase() ?? '?';
            hits.add('${file.path}:${i + 1}  U+$cp');
          }
        }
      }
      expect(hits, isEmpty, reason: 'Emoji found:\n${hits.join('\n')}');
    });
  }
}

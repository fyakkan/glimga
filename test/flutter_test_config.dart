import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';

/// Tests have no system font: without this, plain text renders in the test
/// font where every glyph is 1 em wide (much wider than Roboto / SF Pro), so
/// layout tests would measure nonsense. Loads Roboto from the Flutter SDK
/// cache (what Android shows) and the bundled Fraunces titles.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? '';
  final roboto = FontLoader('Roboto');
  for (final w in ['Regular', 'Medium', 'Bold', 'Black']) {
    final file = File('$root/bin/cache/artifacts/material_fonts/Roboto-$w.ttf');
    if (file.existsSync()) roboto.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await roboto.load();

  final fraunces = FontLoader('Fraunces');
  for (final w in ['SemiBold', 'Bold']) {
    final file = File('assets/fonts/Fraunces-$w.ttf');
    fraunces.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await fraunces.load();
  await testMain();
}

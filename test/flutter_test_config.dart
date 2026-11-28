import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// Loads Roboto from the Flutter SDK cache so text without an explicit
/// family (Material defaults) measures realistically in tests.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? '';
  final roboto = FontLoader('Roboto');
  for (final w in ['Regular', 'Medium', 'Bold', 'Black']) {
    final file = File('$root/bin/cache/artifacts/material_fonts/Roboto-$w.ttf');
    if (file.existsSync()) roboto.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await roboto.load();

  await testMain();
}

import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/log.dart';
import 'core/theme.dart';
import 'data/app_prefs.dart';
import 'data/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _installErrorHandlers();

  // Fonts are bundled in assets/google_fonts/ - never fetch at runtime.
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('assets/google_fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Nunito (google_fonts)'], license);
  });

  try {
    await initializeDateFormatting();
  } on Object catch (error) {
    logWarn('date formatting init failed', error);
  }

  final prefs = await AppPrefs.load();
  runApp(
    ProviderScope(
      overrides: [appPrefsProvider.overrideWithValue(prefs)],
      child: const GlimgaApp(),
    ),
  );
}

/// Never show a red error screen: log errors and render a calm fallback.
void _installErrorHandlers() {
  FlutterError.onError = (details) {
    logWarn('Flutter error: ${details.exceptionAsString()}', details.exception, details.stack);
    if (kDebugMode) FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    logWarn('Uncaught error', error, stack);
    return true;
  };
  ErrorWidget.builder = (details) => const _FriendlyErrorBox();
}

class _FriendlyErrorBox extends StatelessWidget {
  const _FriendlyErrorBox();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.cream,
      child: Center(
        child: Text('✨', textDirection: TextDirection.ltr, style: TextStyle(fontSize: 32)),
      ),
    );
  }
}

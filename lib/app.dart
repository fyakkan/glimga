import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/onboarding/onboarding_screen.dart';
import 'features/settings/settings_controller.dart';
import 'features/today/today_screen.dart';
import 'theme/glimga_theme.dart';

/// Upper bound for system text scaling. Generous (grandparents use large
/// text), but stops layouts from breaking at extreme values.
const double kMaxTextScale = 1.8;

class GlimgaApp extends ConsumerWidget {
  const GlimgaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp(
      title: 'Glimga',
      debugShowCheckedModeBanner: false,
      theme: buildGlimgaTheme(),
      // Bouncing scroll, no Android stretch/glow, on both platforms.
      scrollBehavior: const GlimgaScrollBehavior(),
      locale: Locale(settings.language.name),
      supportedLocales: const [Locale('de'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: media.textScaler.clamp(maxScaleFactor: kMaxTextScale),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: AnimatedSwitcher(
        duration: GlimgaMotion.standard,
        child: settings.onboardingDone
            ? const TodayScreen(key: ValueKey('today'))
            : const OnboardingScreen(key: ValueKey('onboarding')),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../core/responsive.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_theme.dart';

/// Surprise tab (smile unlock, bingo and event of the day).
class SurpriseScreen extends StatelessWidget {
  const SurpriseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: GlimgaSpace.lg, bottom: GlimgaSpace.xxxl),
        child: ResponsiveCenter(
          maxWidth: 560,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.surpriseTitle, style: GlimgaText.display),
              const SizedBox(height: GlimgaSpace.lg),
              Text(s.surpriseIntro, style: GlimgaText.bodyLarge),
            ],
          ),
        ),
      ),
    );
  }
}

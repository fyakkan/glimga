import 'package:flutter/material.dart';

import '../../features/seasonal/christmas_theme.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import '../responsive.dart';
import 'glimga_widgets.dart';

/// A pushed page with a back button, a big title and a scrolling body,
/// width-capped on tablets. Used by the Me menu pages.
class GlimgaSubPage extends StatelessWidget {
  const GlimgaSubPage({super.key, required this.title, required this.children, this.maxWidth = 640});

  final String title;
  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: ChristmasBackdrop()),
          _body(context, s),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, AppStrings s) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: context.gutter - GlimgaSpace.sm),
            child: Row(
              children: [
                GlimgaIconButton(
                  icon: GlimgaIcons.back,
                  label: s.back,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: GlimgaSpace.sm, bottom: GlimgaSpace.xxxl),
              children: [
                ResponsiveCenter(
                  maxWidth: maxWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(header: true, child: Text(title, style: GlimgaText.headline)),
                      const SizedBox(height: GlimgaSpace.xl),
                      ...children,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

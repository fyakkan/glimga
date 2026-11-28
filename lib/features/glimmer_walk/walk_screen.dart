import 'package:flutter/material.dart';

import '../../core/responsive.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';

/// Walk tab intro. The two walk modes arrive in Phase 3; until then they are
/// shown as clearly disabled options with a "Soon" tag.
class WalkScreen extends StatelessWidget {
  const WalkScreen({super.key});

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
              const Align(
                alignment: Alignment.centerLeft,
                child: IconTile(icon: GlimgaIcons.walk, size: 72, background: GlimgaColors.glimmer),
              ),
              const SizedBox(height: GlimgaSpace.xl),
              Semantics(header: true, child: Text(s.walkTitle, style: GlimgaText.display)),
              const SizedBox(height: GlimgaSpace.lg),
              Text(s.walkIntro, style: GlimgaText.bodyLarge),
              const SizedBox(height: GlimgaSpace.xxl),
              _ComingSoonOption(
                icon: GlimgaIcons.route,
                title: s.walkGoSomewhere,
                subtitle: s.walkGoSomewhereSub,
                badge: s.soonBadge,
              ),
              const SizedBox(height: GlimgaSpace.md),
              _ComingSoonOption(
                icon: GlimgaIcons.map,
                title: s.walkSurpriseMe,
                subtitle: s.walkSurpriseMeSub,
                badge: s.soonBadge,
              ),
              const SizedBox(height: GlimgaSpace.lg),
              MetaRow(icon: GlimgaIcons.info, text: s.walkComing),
            ],
          ),
        ),
      ),
    );
  }
}

/// A disabled option: readable (not faded out), marked "Soon", not tappable.
class _ComingSoonOption extends StatelessWidget {
  const _ComingSoonOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badge,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String badge;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: false,
      label: '$title. $subtitle. $badge',
      child: ExcludeSemantics(
        child: GlimgaCard(
          color: GlimgaColors.background,
          padding: const EdgeInsets.all(GlimgaSpace.md),
          child: Row(
            children: [
              IconTile(icon: icon, size: 48, background: GlimgaColors.sand, foreground: GlimgaColors.inkSoft),
              const SizedBox(width: GlimgaSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: GlimgaText.label.copyWith(color: GlimgaColors.inkSoft)),
                    Text(subtitle, style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft)),
                  ],
                ),
              ),
              const SizedBox(width: GlimgaSpace.sm),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: GlimgaSpace.sm + 2, vertical: GlimgaSpace.xs),
                decoration: BoxDecoration(
                  color: GlimgaColors.sand,
                  borderRadius: BorderRadius.circular(GlimgaRadius.sm),
                ),
                child: Text(badge, style: GlimgaText.meta),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

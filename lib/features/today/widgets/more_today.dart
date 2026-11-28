import 'package:flutter/material.dart';

import '../../../core/widgets/glimga_widgets.dart';
import '../../../l10n/app_strings.dart';
import '../../../theme/glimga_icons.dart';
import '../../../theme/glimga_theme.dart';

/// Entry points for the features that follow in Phase 2 and 3.
class MoreToday extends StatelessWidget {
  const MoreToday({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    void soon() => showGlimgaToast(context, s.comingSoon, icon: GlimgaIcons.sparkle);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The one big extra action besides swiping: amber fill, navy text.
        GlimgaCard(
          color: GlimgaColors.glimmer,
          borderColor: GlimgaColors.glimmer,
          onTap: soon,
          semanticLabel: '${s.smileButton}. ${s.smileSub}',
          child: Row(
            children: [
              const IconTile(icon: GlimgaIcons.smile, background: GlimgaColors.surface),
              const SizedBox(width: GlimgaSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.smileButton, style: GlimgaText.navTitle),
                    const SizedBox(height: GlimgaSpace.xs),
                    Text(s.smileSub, style: GlimgaText.body),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: GlimgaSpace.xl),
        SectionTitle(s.moreToday),
        _EntryTile(icon: GlimgaIcons.mission, title: s.missionTitle, subtitle: s.missionSub, badge: s.soonBadge, onTap: soon),
        const SizedBox(height: GlimgaSpace.md),
        _EntryTile(icon: GlimgaIcons.walk, title: s.walkTitle, subtitle: s.walkSub, badge: s.soonBadge, onTap: soon),
        const SizedBox(height: GlimgaSpace.md),
        _EntryTile(icon: GlimgaIcons.news, title: s.newsTitle, subtitle: s.newsSub, badge: s.soonBadge, onTap: soon),
      ],
    );
  }
}

/// Kit "horizontal card": text on the left, tinted icon tile on the right.
class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final b = badge;
    return GlimgaCard(
      onTap: onTap,
      padding: const EdgeInsets.all(GlimgaSpace.md),
      semanticLabel: b == null ? '$title. $subtitle' : '$title. $subtitle. $b',
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GlimgaText.navTitle),
                const SizedBox(height: GlimgaSpace.xs),
                Text(subtitle, style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft)),
                if (b != null) ...[
                  const SizedBox(height: GlimgaSpace.sm),
                  MetaRow(icon: GlimgaIcons.clock, text: b, color: GlimgaColors.teal),
                ],
              ],
            ),
          ),
          const SizedBox(width: GlimgaSpace.lg),
          IconTile(icon: icon, size: 72),
        ],
      ),
    );
  }
}

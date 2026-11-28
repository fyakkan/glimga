import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../l10n/app_strings.dart';

/// Entry points for the features that follow in Phase 2 and 3.
class MoreToday extends StatelessWidget {
  const MoreToday({super.key, this.columns = 1});

  final int columns;

  void _soon(BuildContext context, AppStrings s) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(s.comingSoon), duration: const Duration(seconds: 2)));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final tiles = <Widget>[
      _EntryTile(emoji: '🎯', title: s.missionTitle, subtitle: s.missionSub, color: AppColors.mint, badge: s.soonBadge, onTap: () => _soon(context, s)),
      _EntryTile(emoji: '🚶', title: s.walkTitle, subtitle: s.walkSub, color: AppColors.sky, badge: s.soonBadge, onTap: () => _soon(context, s)),
      _EntryTile(emoji: '📰', title: s.newsTitle, subtitle: s.newsSub, color: AppColors.lilac, badge: s.soonBadge, onTap: () => _soon(context, s)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The one big main action besides swiping.
        AppCard(
          color: AppColors.glimmer,
          onTap: () => _soon(context, s),
          semanticLabel: '${s.smileButton}. ${s.smileSub}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.smileButton, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(s.smileSub, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionTitle(s.moreToday),
        if (columns <= 1)
          for (final t in tiles) Padding(padding: const EdgeInsets.only(bottom: 12), child: t)
        else
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 12.0;
              final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [for (final t in tiles) SizedBox(width: width, child: t)],
              );
            },
          ),
      ],
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
    this.badge,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final b = badge;
    return AppCard(
      color: color,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      semanticLabel: '$title. $subtitle',
      child: Row(
        children: [
          ExcludeSemantics(child: Text(emoji, style: const TextStyle(fontSize: 34))),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.inkSoft)),
              ],
            ),
          ),
          if (b != null) ...[
            const SizedBox(width: 8),
            InfoPill(label: b),
          ],
        ],
      ),
    );
  }
}

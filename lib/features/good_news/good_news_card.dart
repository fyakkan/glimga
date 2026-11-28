import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/links.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/models/common.dart';
import '../../data/models/content_items.dart';
import '../../data/providers.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import '../settings/settings_controller.dart';

/// Newest three items from the cached good_news.json (no network).
List<GoodNewsItem> pickGoodNews(List<GoodNewsItem> all, {int count = 3}) {
  final sorted = [...all]..sort((a, b) {
      final da = a.date;
      final db = b.date;
      if (da == null && db == null) return a.id.compareTo(b.id);
      if (da == null) return 1;
      if (db == null) return -1;
      final byDate = db.compareTo(da);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });
  return sorted.take(count).toList(growable: false);
}

final goodNewsProvider = Provider<AsyncValue<List<GoodNewsItem>>>(
  (ref) => ref.watch(contentProvider).whenData((c) => pickGoodNews(c.goodNews)),
);

/// "3 good things in Munich today": headline, our one-line summary, source
/// and a link to the original. Never the article text. Sample items carry a
/// visible "Sample" label so they are never mistaken for real news.
class GoodNewsCard extends ConsumerWidget {
  const GoodNewsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final news = ref.watch(goodNewsProvider);

    final Widget body = switch (news) {
      AsyncData(:final value) when value.isEmpty => _Message(
          key: const Key('news-empty'),
          icon: GlimgaIcons.news,
          title: s.newsEmpty,
        ),
      AsyncData(:final value) => _NewsList(items: value),
      AsyncError() => _Message(
          key: const Key('news-error'),
          icon: GlimgaIcons.error,
          title: s.newsError,
          actionLabel: s.retry,
          onAction: () => ref.invalidate(contentProvider),
        ),
      _ => const _NewsSkeleton(),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const IconTile(icon: GlimgaIcons.news, size: 44),
            const SizedBox(width: GlimgaSpace.md),
            Expanded(
              child: Semantics(header: true, child: Text(s.newsTitle, style: GlimgaText.navTitle)),
            ),
          ],
        ),
        const SizedBox(height: GlimgaSpace.md),
        GlimgaCard(child: AnimatedSwitcher(duration: GlimgaMotion.standard, child: body)),
      ],
    );
  }
}

class _NewsList extends ConsumerWidget {
  const _NewsList({required this.items});

  final List<GoodNewsItem> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final language = ref.watch(settingsProvider.select((st) => st.language));
    final anySample = items.any((i) => i.sample);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const Separator(vertical: GlimgaSpace.lg),
          _NewsItem(item: items[i], language: language, strings: s),
        ],
        if (anySample) ...[
          const SizedBox(height: GlimgaSpace.lg),
          MetaRow(icon: GlimgaIcons.info, text: s.newsSampleNote),
        ],
      ],
    );
  }
}

class _NewsItem extends StatelessWidget {
  const _NewsItem({required this.item, required this.language, required this.strings});

  final GoodNewsItem item;
  final AppLanguage language;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final s = strings;
    final summary = item.summary.resolve(language);
    final source = item.source;
    final url = item.url;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (item.sample) ...[
          GlimmerTag(key: Key('news-sample-${item.id}'), text: s.newsSample),
          const SizedBox(height: GlimgaSpace.sm),
        ],
        Text(item.headline.resolve(language), style: GlimgaText.label),
        if (summary.isNotEmpty) ...[
          const SizedBox(height: GlimgaSpace.xs),
          Text(summary, style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft)),
        ],
        const SizedBox(height: GlimgaSpace.sm),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: GlimgaSpace.lg,
          children: [
            if (source.isNotEmpty) Text(s.newsSource(source), style: GlimgaText.meta.copyWith(color: GlimgaColors.inkSoft)),
            if (url.isNotEmpty)
              GlimgaButton(
                label: s.newsRead,
                icon: GlimgaIcons.openLink,
                kind: GlimgaButtonKind.link,
                expand: false,
                onPressed: () => unawaited(openExternalUrl(url)),
              ),
          ],
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({super.key, required this.icon, required this.title, this.actionLabel, this.onAction});

  final IconData icon;
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MetaRow(icon: icon, text: title),
        if (label != null && onAction != null) ...[
          const SizedBox(height: GlimgaSpace.md),
          GlimgaButton(label: label, icon: GlimgaIcons.replay, kind: GlimgaButtonKind.secondary, onPressed: onAction),
        ],
      ],
    );
  }
}

class _NewsSkeleton extends StatelessWidget {
  const _NewsSkeleton();

  @override
  Widget build(BuildContext context) => Skeleton(
        key: const Key('news-loading'),
        child: Column(
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(height: GlimgaSpace.xl),
              const SkeletonLines(lines: 3),
            ],
          ],
        ),
      );
}

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/links.dart';
import '../../core/widgets/content_gate.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../core/widgets/place_photo.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/sub_page.dart';
import '../../data/content_repository.dart';
import '../../data/fallback_photos.dart';
import '../../data/models/common.dart';
import '../../data/models/place.dart';
import '../../data/providers.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import 'settings_controller.dart';

Future<void> openPhotoCredits(BuildContext context) =>
    Navigator.of(context).push<void>(CupertinoPageRoute(builder: (_) => const PhotoCreditsPage()));

/// One bundled photo and what it shows.
class PhotoCredit {
  const PhotoCredit({required this.photo, required this.subject});

  final PlacePhoto photo;

  /// Place or event name; empty for the general Munich views.
  final String subject;
}

/// Every bundled photo once (places, events, general Munich views), in a
/// stable order. Licence compliance: each one is listed with author,
/// licence and source page.
List<PhotoCredit> allPhotoCredits(ContentBundle content, AppLanguage language) {
  final seen = <String>{};
  final credits = <PhotoCredit>[];
  void add(PlacePhoto photo, String subject) {
    if (photo.isEmpty || !seen.add(photo.imageAsset)) return;
    credits.add(PhotoCredit(photo: photo, subject: subject));
  }

  for (final p in content.places) {
    add(p.photo, p.name.resolve(language));
  }
  for (final e in content.events) {
    add(e.photo, e.name.resolve(language));
  }
  for (final photo in fallbackPhotos.values) {
    add(photo, '');
  }
  return credits;
}

/// "Photo credits": all bundled photos with author, licence and a link to
/// the source page (reachable from the Me menu).
class PhotoCreditsPage extends ConsumerWidget {
  const PhotoCreditsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final language = ref.watch(settingsProvider.select((x) => x.language));
    final contentAsync = ref.watch(contentProvider);

    final List<Widget> body = switch (contentAsync) {
      AsyncData(:final value) => [
          for (final (index, credit) in allPhotoCredits(value, language).indexed) ...[
            if (index > 0) const SizedBox(height: GlimgaSpace.md),
            _CreditRow(credit: credit, strings: s),
          ],
        ],
      AsyncError() => [ContentErrorBox(onRetry: () => ref.invalidate(contentProvider))],
      _ => [const Skeleton(key: Key('credits-loading'), child: SkeletonLines(lines: 6, lineHeight: 24))],
    };

    return GlimgaSubPage(
      title: s.photoCredits,
      children: [
        Text(s.photoCreditsIntro, style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft)),
        const SizedBox(height: GlimgaSpace.xl),
        ...body,
      ],
    );
  }
}

class _CreditRow extends StatelessWidget {
  const _CreditRow({required this.credit, required this.strings});

  final PhotoCredit credit;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final photo = credit.photo;
    final subject = credit.subject.isEmpty ? strings.munichView : credit.subject;
    return GlimgaCard(
      key: Key('credit-${photo.imageAsset}'),
      padding: const EdgeInsets.all(GlimgaSpace.md),
      semanticLabel: '$subject. ${strings.photoAttribution(photo.author, photo.licence)}. ${strings.openSource}',
      onTap: () async {
        final ok = await openExternalUrl(photo.sourceUrl);
        if (!ok && context.mounted) showGlimgaToast(context, strings.linkFailed, icon: GlimgaIcons.info);
      },
      child: Row(
        children: [
          SizedBox.square(
            dimension: 64,
            child: PlacePhotoView(photo: photo, fallbackIcon: GlimgaIcons.map, height: 64, radius: GlimgaRadius.sm),
          ),
          const SizedBox(width: GlimgaSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(subject, style: GlimgaText.label),
                const SizedBox(height: GlimgaSpace.xs),
                Text(
                  strings.photoAttribution(photo.author, photo.licence),
                  style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft),
                ),
              ],
            ),
          ),
          const SizedBox(width: GlimgaSpace.sm),
          const Icon(GlimgaIcons.openLink, color: GlimgaColors.teal),
        ],
      ),
    );
  }
}

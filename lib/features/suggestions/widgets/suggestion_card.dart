import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/links.dart';
import '../../../core/sun.dart';
import '../../../core/widgets/glimga_sheet.dart';
import '../../../core/widgets/glimga_widgets.dart';
import '../../../core/widgets/place_photo.dart';
import '../../../data/models/common.dart';
import '../../../data/models/place.dart';
import '../../../l10n/app_strings.dart';
import '../../../theme/glimga_icons.dart';
import '../../../theme/glimga_theme.dart';
import '../engine/suggestion_models.dart';

/// "Dry, 4 °C, getting dark → perfect weather for mulled wine & lights".
String whyNowLine(AppStrings s, SuggestionContext ctx, Suggestion suggestion) {
  final w = ctx.weather;
  final word = s.weatherWord(w.condition);
  final weatherBit = '${word[0].toUpperCase()}${word.substring(1)}, ${w.roundedTemp} °C';
  final darkBit = switch (ctx.daylight) {
    DaylightPhase.darkSoon => ', ${s.gettingDark}',
    DaylightPhase.dark => ', ${s.alreadyDark}',
    DaylightPhase.day => '',
  };
  return '$weatherBit$darkBit → ${s.reason(suggestion.mainReason)}';
}

/// One suggestion as a glanceable card (kit "horizontal card" structure:
/// flat white, 1.5 px border, 12 px radius). It never scrolls inside the
/// page; long content is clipped with a fade and everything is available in
/// the details sheet.
class SuggestionCard extends StatelessWidget {
  const SuggestionCard({
    super.key,
    required this.suggestion,
    required this.context,
    required this.language,
    this.phraseHint,
    this.swipeProgress = 0,
  });

  final Suggestion suggestion;
  final SuggestionContext context;
  final AppLanguage language;

  /// Shown only for non-locals; resolved by the stack.
  final PhraseHint? phraseHint;

  /// -100 (left) .. 100 (right) while dragging, for the feedback stamp.
  final int swipeProgress;

  @override
  Widget build(BuildContext buildContext) {
    final s = AppStrings(language);
    final sug = suggestion;
    final hint = phraseHint;
    final description = sug.description.resolve(language);

    void openDetails() => unawaited(
      showSuggestionDetails(buildContext, suggestion: sug, context: context, language: language, phraseHint: hint),
    );

    final summary = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SuggestionCategoryRow(suggestion: sug, strings: s),
        const SizedBox(height: GlimgaSpace.lg),
        Text(sug.title.resolve(language), style: GlimgaText.cardTitle),
        const SizedBox(height: GlimgaSpace.md),
        InfoTip(text: whyNowLine(s, context, sug)),
        const SizedBox(height: GlimgaSpace.md),
        SuggestionMeta(suggestion: sug, strings: s),
        if (hint != null) ...[const SizedBox(height: GlimgaSpace.md), _PhraseBox(hint: hint, language: language)],
        if (description.isNotEmpty) ...[
          const SizedBox(height: GlimgaSpace.md),
          Text(description, style: GlimgaText.body, maxLines: 3, overflow: TextOverflow.ellipsis),
        ],
      ],
    );

    // The photo band follows the card height (fixed by the stack), so small
    // phones keep room for the title and the "why now" box.
    final body = LayoutBuilder(
      builder: (context, c) => Column(
        children: [
          _CardPhotoBand(
            suggestion: sug,
            language: language,
            height: cardPhotoHeight(c.maxHeight, hasPhoto: !sug.photo.isEmpty),
          ),
          Expanded(
            child: Stack(
              children: [
                // Deliberately non-scrolling viewport: clips instead of
                // overflowing and never steals vertical drags from the page.
                Positioned.fill(
                  child: SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(GlimgaSpace.lg, GlimgaSpace.lg, GlimgaSpace.lg, GlimgaSpace.sm),
                    child: summary,
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 28,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00FFFFFF), GlimgaColors.surface],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const ColoredBox(
            color: GlimgaColors.border,
            child: SizedBox(height: 1.5, width: double.infinity),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: GlimgaSpace.lg),
            child: Align(
              alignment: Alignment.centerLeft,
              child: GlimgaButton(
                label: s.moreInfo,
                icon: GlimgaIcons.info,
                kind: GlimgaButtonKind.link,
                expand: false,
                onPressed: openDetails,
              ),
            ),
          ),
        ],
      ),
    );

    final progress = swipeProgress.clamp(-100, 100) / 100;
    return Semantics(
      container: true,
      label: sug.title.resolve(language),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: GlimgaColors.surface,
          borderRadius: BorderRadius.circular(GlimgaRadius.md),
          border: Border.all(color: GlimgaColors.border, width: GlimgaSize.cardBorder),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(GlimgaRadius.md),
          child: Stack(
            children: [
              Positioned.fill(child: body),
              if (progress.abs() > 0.05)
                Positioned(
                  top: GlimgaSpace.lg,
                  left: progress > 0 ? GlimgaSpace.lg : null,
                  right: progress < 0 ? GlimgaSpace.lg : null,
                  child: Opacity(
                    opacity: progress.abs().clamp(0.0, 1.0),
                    child: _SwipeStamp(
                      label: progress > 0 ? s.illDoIt : s.nextCard,
                      icon: progress > 0 ? GlimgaIcons.favorite : GlimgaIcons.skipCard,
                      color: progress > 0 ? GlimgaColors.success : GlimgaColors.ink,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Everything about a suggestion, in a scrollable bottom sheet.
Future<void> showSuggestionDetails(
  BuildContext buildContext, {
  required Suggestion suggestion,
  required SuggestionContext context,
  required AppLanguage language,
  PhraseHint? phraseHint,
}) {
  return showGlimgaSheet<void>(
    buildContext,
    builder: (_, controller) => _SuggestionDetailsSheet(
      controller: controller,
      suggestion: suggestion,
      suggestionContext: context,
      language: language,
      phraseHint: phraseHint,
    ),
  );
}

class _SuggestionDetailsSheet extends StatelessWidget {
  const _SuggestionDetailsSheet({
    required this.controller,
    required this.suggestion,
    required this.suggestionContext,
    required this.language,
    this.phraseHint,
  });

  final ScrollController controller;
  final Suggestion suggestion;
  final SuggestionContext suggestionContext;
  final AppLanguage language;
  final PhraseHint? phraseHint;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(language);
    final sug = suggestion;
    final hint = phraseHint;
    final description = sug.description.resolve(language);

    return GlimgaSheetBody(
      controller: controller,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!sug.photo.isEmpty) ...[
            PlacePhotoView(
              photo: sug.photo,
              fallbackIcon: GlimgaIcons.category(sug.category),
              height: 200,
              radius: GlimgaRadius.md,
              semanticLabel: s.photoOf(sug.title.resolve(language)),
            ),
            PhotoAttribution(photo: sug.photo, strings: s),
            const SizedBox(height: GlimgaSpace.md),
          ],
          SuggestionCategoryRow(suggestion: sug, strings: s),
          const SizedBox(height: GlimgaSpace.lg),
          Text(sug.title.resolve(language), style: GlimgaText.title),
          const SizedBox(height: GlimgaSpace.lg),
          InfoTip(text: whyNowLine(s, suggestionContext, sug)),
          const SizedBox(height: GlimgaSpace.lg),
          SuggestionMeta(suggestion: sug, strings: s),
          if (description.isNotEmpty) ...[
            const SizedBox(height: GlimgaSpace.lg),
            Text(description, style: GlimgaText.bodyLarge),
          ],
          if (hint != null) ...[const SizedBox(height: GlimgaSpace.lg), _PhraseBox(hint: hint, language: language)],
          if (!sug.verified) ...[
            const SizedBox(height: GlimgaSpace.md),
            MetaRow(icon: GlimgaIcons.info, text: s.notVerified),
          ],
          if (sug.muenchenDeUrl.isNotEmpty) ...[
            const SizedBox(height: GlimgaSpace.lg),
            _MuenchenDeButton(url: sug.muenchenDeUrl, label: s.moreOnMuenchenDe, failed: s.linkFailed),
          ],
          const SizedBox(height: GlimgaSpace.xl),
          GlimgaButton(
            label: s.close,
            kind: GlimgaButtonKind.secondary,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}

/// Height of the photo band for a card of [cardHeight]. Small cards (small
/// phone at large text) get no band – the photo stays in "More info" – so
/// the title and the "why now" box keep their room. Without a photo URL
/// (e.g. events) only a slim drawn strip is shown.
double cardPhotoHeight(double cardHeight, {required bool hasPhoto}) {
  if (!cardHeight.isFinite || cardHeight < 340) return 0;
  if (!hasPhoto) return 44;
  return (cardHeight * 0.3).clamp(90.0, 170.0);
}

/// Photo band at the top of a card (fallback drawing when there is none).
class _CardPhotoBand extends StatelessWidget {
  const _CardPhotoBand({required this.suggestion, required this.language, required this.height});

  final Suggestion suggestion;
  final AppLanguage language;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (height <= 0) return const SizedBox.shrink();
    final s = AppStrings(language);
    return PlacePhotoView(
      key: Key('card-photo-${suggestion.id}'),
      photo: suggestion.photo,
      fallbackIcon: GlimgaIcons.category(suggestion.category),
      height: height,
      semanticLabel: suggestion.photo.isEmpty ? null : s.photoOf(suggestion.title.resolve(language)),
    );
  }
}

/// "Photo: author, licence, Wikimedia Commons" – opens the source page.
class PhotoAttribution extends StatelessWidget {
  const PhotoAttribution({super.key, required this.photo, required this.strings});

  final PlacePhoto photo;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final text = strings.photoAttribution(photo.author, photo.licence);
    return GlimgaButton(
      key: const Key('photo-attribution'),
      label: text,
      icon: GlimgaIcons.openLink,
      kind: GlimgaButtonKind.link,
      expand: false,
      onPressed: () async {
        final ok = await openExternalUrl(photo.sourceUrl);
        if (!ok && context.mounted) showGlimgaToast(context, strings.linkFailed, icon: GlimgaIcons.info);
      },
    );
  }
}

class SuggestionCategoryRow extends StatelessWidget {
  const SuggestionCategoryRow({super.key, required this.suggestion, required this.strings});

  final Suggestion suggestion;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final sug = suggestion;
    return Row(
      children: [
        IconTile(icon: GlimgaIcons.category(sug.category)),
        const SizedBox(width: GlimgaSpace.md),
        Expanded(
          child: Text(
            [strings.categoryLabel(sug.category), if (sug.area.isNotEmpty) sug.area].join(' · '),
            style: GlimgaText.meta.copyWith(color: GlimgaColors.inkSoft),
          ),
        ),
      ],
    );
  }
}

/// Free/paid, duration, indoor/outdoor and timing. Exact times are shown for
/// places and verified events only; unverified events get vague wording.
class SuggestionMeta extends StatelessWidget {
  const SuggestionMeta({super.key, required this.suggestion, required this.strings});

  final Suggestion suggestion;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final sug = suggestion;
    final s = strings;
    final opens = sug.opensAt;
    final closes = sug.closesAt;
    final month = sug.startMonth;
    final isEvent = sug.kind == SuggestionKind.event;
    final List<Widget> timing;
    if (isEvent && !sug.verified) {
      // Never show an exact date/time for unverified events.
      timing = [if (month != null) MetaRow(icon: GlimgaIcons.calendar, text: s.usualTime(month))];
    } else if (opens != null) {
      timing = [MetaRow(icon: GlimgaIcons.clock, text: s.opensAt(opens.format()))];
    } else if (closes != null && isEvent) {
      timing = [MetaRow(icon: GlimgaIcons.clock, text: s.openUntil(closes.format()))];
    } else {
      timing = const [];
    }
    return Wrap(
      spacing: GlimgaSpace.lg,
      runSpacing: GlimgaSpace.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (sug.free)
          GlimmerTag(text: s.free, icon: GlimgaIcons.free)
        else
          MetaRow(icon: GlimgaIcons.paid, text: s.paidLabel),
        MetaRow(icon: GlimgaIcons.duration, text: s.durationLabel(sug.durationMinutes)),
        MetaRow(icon: sug.indoor ? GlimgaIcons.indoor : GlimgaIcons.outdoor, text: sug.indoor ? s.indoor : s.outdoor),
        ...timing,
      ],
    );
  }
}

class _PhraseBox extends StatelessWidget {
  const _PhraseBox({required this.hint, required this.language});

  final PhraseHint hint;
  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(language);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(GlimgaSpace.md),
      decoration: BoxDecoration(color: GlimgaColors.glimmerSoft, borderRadius: BorderRadius.circular(GlimgaRadius.sm)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(GlimgaIcons.speech, size: 22, color: GlimgaColors.ink),
          const SizedBox(width: GlimgaSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.bavarianHint, style: GlimgaText.meta.copyWith(color: GlimgaColors.inkSoft)),
                const SizedBox(height: 2),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '„${hint.phrase}“',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      TextSpan(text: ' = ${hint.meaning.resolve(language)}'),
                    ],
                  ),
                  style: GlimgaText.label,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MuenchenDeButton extends StatelessWidget {
  const _MuenchenDeButton({required this.url, required this.label, required this.failed});

  final String url;
  final String label;
  final String failed;

  @override
  Widget build(BuildContext context) {
    return GlimgaButton(
      label: label,
      icon: GlimgaIcons.openLink,
      kind: GlimgaButtonKind.secondary,
      onPressed: () async {
        final ok = await openExternalUrl(url);
        if (!ok && context.mounted) showGlimgaToast(context, failed, icon: GlimgaIcons.info);
      },
    );
  }
}

class _SwipeStamp extends StatelessWidget {
  const _SwipeStamp({required this.label, required this.icon, required this.color});

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: GlimgaSpace.md, vertical: GlimgaSpace.sm),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(GlimgaRadius.sm)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: GlimgaColors.onInk),
          const SizedBox(width: GlimgaSpace.xs + 2),
          Text(label, style: GlimgaText.label.copyWith(color: GlimgaColors.onInk)),
        ],
      ),
    );
  }
}

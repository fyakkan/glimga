import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/links.dart';
import '../../../core/sun.dart';
import '../../../core/widgets/glimga_pressable.dart';
import '../../../core/widgets/glimga_sheet.dart';
import '../../../core/widgets/glimga_widgets.dart';
import '../../../core/widgets/place_photo.dart';
import '../../../data/models/common.dart';
import '../../../data/models/place.dart';
import '../../../l10n/app_strings.dart';
import '../../../theme/glimga_icons.dart';
import '../../../theme/glimga_theme.dart';
import '../engine/suggestion_models.dart';
import '../suggestions_controller.dart';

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

/// What the card says about timing: exact hours only for places and
/// verified events, "Usually in Advent" for unverified events, otherwise
/// "Anytime".
String cardTimeInfo(AppStrings s, Suggestion sug) {
  final opens = sug.opensAt;
  final closes = sug.closesAt;
  final month = sug.startMonth;
  if (sug.kind == SuggestionKind.event && !sug.verified) {
    return month != null ? s.usualTime(month) : s.anytime;
  }
  if (opens != null) return s.opensAt(opens.format());
  if (closes != null) return s.openUntil(closes.format());
  return s.anytime;
}

/// One suggestion as a full-bleed photo card: the photo fills the rounded
/// card, a dark gradient at the bottom carries the white title, area and
/// timing; the "why now" chip and the save button float on top. It never
/// scrolls; everything else is in "More info".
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

  /// Shown only for non-locals (in "More info"); resolved by the stack.
  final PhraseHint? phraseHint;

  /// -100 (left) .. 100 (right) while dragging, for the feedback stamp.
  final int swipeProgress;

  @override
  Widget build(BuildContext buildContext) {
    final s = AppStrings(language);
    final sug = suggestion;
    final hint = phraseHint;
    final title = sug.title.resolve(language);

    void openDetails() => unawaited(
      showSuggestionDetails(buildContext, suggestion: sug, context: context, language: language, phraseHint: hint),
    );

    final progress = swipeProgress.clamp(-100, 100) / 100;
    return Semantics(
      container: true,
      label: title,
      onTap: openDetails,
      onTapHint: s.moreInfo,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(GlimgaRadius.lg),
        child: LayoutBuilder(
          builder: (_, c) {
            // Short cards (small phone, large text) keep the buttons below
            // visible: fewer title lines, a shorter fade, a one-line chip.
            final compact = c.maxHeight.isFinite && c.maxHeight < 380;
            // Very short (360 dp phone, German, 1.3x): no chip and no link
            // row; tapping the card still opens "More info".
            final tiny = c.maxHeight.isFinite && c.maxHeight < 270;
            return Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: GlimgaColors.ink,
                  child: PlacePhotoView(
                    key: Key('card-photo-${sug.id}'),
                    photo: sug.photo,
                    fallbackIcon: GlimgaIcons.category(sug.category),
                    semanticLabel: sug.photo.isEmpty ? null : s.photoOf(title),
                  ),
                ),
                // Soft look over the lower ~45 % of every photo.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: c.maxHeight.isFinite ? c.maxHeight * 0.45 : 200,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            GlimgaColors.photoScrim.withValues(alpha: 0),
                            GlimgaColors.photoScrim.withValues(alpha: GlimgaPhoto.scrimBottom * 0.6),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Tap anywhere on the photo for details ("More info" below
                // is the visible, accessible way).
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: openDetails),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _CardBottom(
                    title: title,
                    area: sug.area,
                    time: cardTimeInfo(s, sug),
                    moreInfo: s.moreInfo,
                    compact: compact,
                    showMoreInfo: !tiny,
                    onMoreInfo: openDetails,
                  ),
                ),
                Positioned(
                  top: GlimgaSpace.md,
                  left: GlimgaSpace.md,
                  right: GlimgaSpace.md,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: tiny
                              ? null
                              : _WhyNowChip(text: whyNowLine(s, context, sug), maxLines: compact ? 1 : 2),
                        ),
                      ),
                      const SizedBox(width: GlimgaSpace.sm),
                      SaveIdeaButton(id: sug.id, strings: s),
                    ],
                  ),
                ),
                if (progress.abs() > 0.05)
                  Center(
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
            );
          },
        ),
      ),
    );
  }
}

/// Title, area + timing and "More info" on a scrim that is at least
/// [GlimgaPhoto.scrimUnderText] dark wherever text sits, whatever its height.
class _CardBottom extends StatelessWidget {
  const _CardBottom({
    required this.title,
    required this.area,
    required this.time,
    required this.moreInfo,
    required this.compact,
    required this.showMoreInfo,
    required this.onMoreInfo,
  });

  final String title;
  final String area;
  final String time;
  final String moreInfo;
  final bool compact;
  final bool showMoreInfo;
  final VoidCallback onMoreInfo;

  @override
  Widget build(BuildContext context) {
    const under = GlimgaPhoto.scrimUnderText;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IgnorePointer(
          child: SizedBox(
            height: compact ? 32 : 56,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    GlimgaColors.photoScrim.withValues(alpha: 0),
                    GlimgaColors.photoScrim.withValues(alpha: under),
                  ],
                ),
              ),
            ),
          ),
        ),
        DecoratedBox(
          key: const Key('card-scrim'),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                GlimgaColors.photoScrim.withValues(alpha: under),
                GlimgaColors.photoScrim.withValues(alpha: GlimgaPhoto.scrimBottom),
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(GlimgaSpace.lg, 0, GlimgaSpace.lg, GlimgaSpace.xs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  key: const Key('card-title'),
                  style: GlimgaText.photoTitle,
                  maxLines: compact ? 2 : 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: GlimgaSpace.sm),
                // Area on the left, timing on the right edge; each may take
                // up to half the width and ellipsizes beyond that.
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (area.isNotEmpty)
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(GlimgaIcons.location, size: 20, color: GlimgaColors.onPhoto),
                            const SizedBox(width: GlimgaSpace.xs),
                            Flexible(
                              child: Text(
                                area,
                                style: GlimgaText.photoMeta,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(width: GlimgaSpace.md),
                    Flexible(
                      child: Text(
                        time,
                        key: const Key('card-time'),
                        style: GlimgaText.photoMeta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
                if (!showMoreInfo) const SizedBox(height: GlimgaSpace.md),
                if (showMoreInfo)
                  GlimgaPressable(
                    onTap: onMoreInfo,
                    semanticLabel: moreInfo,
                    child: SizedBox(
                      height: GlimgaSize.minTap,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(GlimgaIcons.info, size: 20, color: GlimgaColors.onPhoto),
                          const SizedBox(width: GlimgaSpace.xs + 2),
                          Text(
                            moreInfo,
                            style: GlimgaText.photoMeta.copyWith(
                              decoration: TextDecoration.underline,
                              decorationColor: GlimgaColors.onPhoto,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// "Dry, 4 °C → perfect weather for mulled wine & lights" on the photo.
class _WhyNowChip extends StatelessWidget {
  const _WhyNowChip({required this.text, required this.maxLines});

  final String text;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('card-why-now'),
      padding: const EdgeInsets.symmetric(horizontal: GlimgaSpace.md, vertical: GlimgaSpace.sm),
      decoration: BoxDecoration(color: GlimgaPhoto.chipColor, borderRadius: BorderRadius.circular(GlimgaRadius.md)),
      child: Text(text, style: GlimgaText.photoMeta, maxLines: maxLines, overflow: TextOverflow.ellipsis),
    );
  }
}

/// Round bookmark on the photo: saves the idea (same list as "I'll do it"),
/// filled when saved; tapping again removes it.
class SaveIdeaButton extends ConsumerWidget {
  const SaveIdeaButton({super.key, required this.id, required this.strings});

  final String id;
  final AppStrings strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedProvider.select((list) => list.contains(id)));
    return Semantics(
      button: true,
      toggled: saved,
      label: saved ? strings.savedIdea : strings.saveIdea,
      excludeSemantics: true,
      child: GlimgaPressable(
        key: Key('card-save-$id'),
        onTap: () {
          final notifier = ref.read(savedProvider.notifier);
          if (saved) {
            unawaited(notifier.remove(id));
            showGlimgaToast(context, strings.removedSaved, icon: GlimgaIcons.bookmark);
          } else {
            unawaited(notifier.save(id));
            showGlimgaToast(context, strings.savedSnack, icon: GlimgaIcons.bookmark);
          }
        },
        child: Container(
          width: GlimgaSize.minTap,
          height: GlimgaSize.minTap,
          decoration: BoxDecoration(color: GlimgaPhoto.chipColor, shape: BoxShape.circle),
          child: Icon(
            GlimgaIcons.bookmark,
            key: Key(saved ? 'card-saved-icon' : 'card-save-icon'),
            size: 26,
            fill: saved ? 1 : 0,
            color: GlimgaColors.onPhoto,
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

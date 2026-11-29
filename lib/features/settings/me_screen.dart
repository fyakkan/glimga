import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/responsive.dart';
import '../../core/widgets/content_gate.dart';
import '../../core/widgets/glimga_menu.dart';
import '../../core/widgets/glimga_sheet.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/sub_page.dart';
import '../../data/models/common.dart';
import '../../data/providers.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import '../glimmer_walk/walk_progress.dart';
import '../mission/mission_state.dart';
import '../shell/shell_scope.dart';
import '../smile_unlock/surprise_state.dart';
import '../suggestions/swipe_hints.dart';
import '../suggestions/glimmer_log.dart';
import '../suggestions/suggestions_controller.dart';
import '../suggestions/widgets/filters_panel.dart';
import '../../core/widgets/place_photo.dart';
import '../../data/models/weather.dart';
import '../suggestions/engine/suggestion_models.dart';
import '../suggestions/widgets/suggestion_card.dart';
import 'photo_credits_page.dart';
import 'settings_controller.dart';

/// Me tab: this week's glimmers, then a grouped menu (iOS settings style).
/// No licence text here; credits and about have their own pages.
class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    final savedCount = ref.watch(savedProvider.select((l) => l.length));
    final filtersOn = filtersActive(ref.watch(filtersProvider));

    // No Scaffold here: the app shell owns it (bottom bar / rail).
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: GlimgaSpace.xxxl),
        child: ResponsiveCenter(
          maxWidth: 640,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: GlimgaSpace.lg),
              Semantics(header: true, child: Text(s.meTitle, style: GlimgaText.headline)),
              const SizedBox(height: GlimgaSpace.lg),
              const _GlimmerCounter(),
              const SizedBox(height: GlimgaSpace.xl),
              GlimgaMenuGroup(
                children: [
                  GlimgaMenuRow(
                    key: const Key('me-saved'),
                    icon: GlimgaIcons.bookmark,
                    label: s.savedPlans,
                    value: '$savedCount',
                    onTap: () => unawaited(_push(context, const SavedIdeasPage())),
                  ),
                  GlimgaMenuRow(
                    key: const Key('me-filters'),
                    icon: GlimgaIcons.filters,
                    label: s.filtersButton,
                    value: filtersOn ? s.filtersOnShort : null,
                    onTap: () => unawaited(showFiltersSheet(context)),
                  ),
                ],
              ),
              const SizedBox(height: GlimgaSpace.xl),
              GlimgaMenuGroup(
                children: [
                  GlimgaMenuRow(
                    key: const Key('me-language'),
                    icon: GlimgaIcons.language,
                    label: s.languageLabel,
                    value: settings.language == AppLanguage.de ? 'Deutsch' : 'English',
                    onTap: () => unawaited(_showLanguageSheet(context)),
                  ),
                  GlimgaMenuSwitchRow(
                    key: const Key('me-local'),
                    icon: GlimgaIcons.local,
                    label: s.fromMunichQuestion,
                    subtitle: s.fromMunichSettingHint,
                    value: settings.isLocal,
                    onChanged: (v) => unawaited(controller.setIsLocal(isLocal: v)),
                  ),
                ],
              ),
              const SizedBox(height: GlimgaSpace.xl),
              GlimgaMenuGroup(
                children: [
                  GlimgaMenuRow(
                    key: const Key('me-credits'),
                    icon: GlimgaIcons.photo,
                    label: s.photoCredits,
                    onTap: () => unawaited(openPhotoCredits(context)),
                  ),
                  GlimgaMenuRow(
                    key: const Key('me-about'),
                    icon: GlimgaIcons.privacy,
                    label: s.aboutPrivacy,
                    onTap: () => unawaited(_push(context, const AboutPage())),
                  ),
                ],
              ),
              const SizedBox(height: GlimgaSpace.xl),
              GlimgaMenuGroup(
                children: [
                  GlimgaMenuRow(
                    key: const Key('me-fresh-start'),
                    icon: GlimgaIcons.freshStart,
                    label: s.freshStart,
                    onTap: () => unawaited(_confirmFreshStart(context, ref)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Start today fresh": clears ONLY today's surprise, bingo, mission, walk
/// progress and deck position (settings, filters, saved ideas and other
/// days stay), then jumps to Today.
Future<void> _confirmFreshStart(BuildContext context, WidgetRef ref) async {
  final s = AppStrings.of(context);
  final ok = await showCupertinoDialog<bool>(
    context: context,
    builder: (dialogContext) => CupertinoAlertDialog(
      title: Text(s.freshStart),
      content: Text(s.freshStartQuestion),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(s.cancel),
        ),
        CupertinoDialogAction(
          key: const Key('fresh-start-confirm'),
          isDestructiveAction: true,
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(s.freshStartConfirm),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  await ref.read(surpriseUnlockProvider.notifier).lock();
  await ref.read(bingoCheckedProvider.notifier).clearToday();
  await ref.read(missionLogProvider.notifier).resetToday();
  await ref.read(walkProgressProvider.notifier).restartAll();
  await ref.read(swipeHintsProvider.notifier).reset();
  ref.read(deckResetProvider.notifier).reset();
  if (!context.mounted) return;
  ShellTabScope.select(context, ShellTab.today);
  showGlimgaToast(context, s.freshStartDone, icon: GlimgaIcons.freshStart);
}

Future<void> _push(BuildContext context, Widget page) =>
    Navigator.of(context).push<void>(CupertinoPageRoute(builder: (_) => page));

/// Deutsch / English as two big choices in a small sheet.
Future<void> _showLanguageSheet(BuildContext context) => showGlimgaSheet<void>(
  context,
  size: 0.5,
  builder: (_, scroll) => GlimgaSheetBody(controller: scroll, child: const _LanguageChoice()),
);

class _LanguageChoice extends ConsumerWidget {
  const _LanguageChoice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final language = ref.watch(settingsProvider.select((x) => x.language));
    Widget choice(AppLanguage l, String label) => Padding(
      padding: const EdgeInsets.only(bottom: GlimgaSpace.md),
      child: GlimgaChoiceTile(
        key: Key('language-${l.name}'),
        label: label,
        icon: GlimgaIcons.language,
        selected: language == l,
        onTap: () {
          unawaited(ref.read(settingsProvider.notifier).setLanguage(l));
          unawaited(Navigator.of(context).maybePop());
        },
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(header: true, child: Text(s.languageLabel, style: GlimgaText.title)),
        const SizedBox(height: GlimgaSpace.xl),
        choice(AppLanguage.de, 'Deutsch'),
        choice(AppLanguage.en, 'English'),
      ],
    );
  }
}

class _GlimmerCounter extends ConsumerWidget {
  const _GlimmerCounter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final count = ref.watch(glimmersThisWeekProvider);
    return GlimgaCard(
      color: GlimgaColors.sand,
      borderColor: GlimgaColors.sand,
      padding: const EdgeInsets.all(GlimgaSpace.lg),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: GlimgaColors.glimmer,
              borderRadius: BorderRadius.circular(GlimgaRadius.md),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.all(GlimgaSpace.xs),
                child: Text('$count', style: GlimgaText.headline),
              ),
            ),
          ),
          const SizedBox(width: GlimgaSpace.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.glimmersThisWeek(count), style: GlimgaText.label),
                const SizedBox(height: GlimgaSpace.xs),
                Text(s.glimmersHint, style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Saved ideas": everything saved with "I'll do it" or Save.
class SavedIdeasPage extends StatelessWidget {
  const SavedIdeasPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GlimgaSubPage(title: AppStrings.of(context).savedPlans, children: const [_SavedList()]);
  }
}

class _SavedList extends ConsumerWidget {
  const _SavedList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final saved = ref.watch(savedProvider);
    final contentAsync = ref.watch(contentProvider);
    final content = contentAsync.value;
    final settings = ref.watch(settingsProvider);
    final language = settings.language;

    // Saved ids need content for their cards.
    if (saved.isNotEmpty && content == null) {
      return contentAsync.hasError
          ? ContentErrorBox(onRetry: () => ref.invalidate(contentProvider))
          : const Skeleton(key: Key('saved-loading'), child: SkeletonLines(lines: 2, lineHeight: 24));
    }

    // Same data as the Today card (also when the idea is not suggested
    // right now: closed, weather or filters).
    final ctx = SuggestionContext(
      now: ref.watch(effectiveNowProvider),
      weather: ref.watch(effectiveWeatherProvider) ?? Weather.fallback,
      filters: ref.watch(filtersProvider),
    );
    final engine = ref.watch(suggestionEngineProvider);
    final cards = <Suggestion>[
      for (final id in saved)
        ?engine.describe(place: content?.placeById(id), event: content?.eventById(id), context: ctx),
    ];

    if (cards.isEmpty) {
      return Text(s.noSavedPlans, style: GlimgaText.bodyLarge.copyWith(color: GlimgaColors.inkSoft));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, sug) in cards.indexed) ...[
          if (index > 0) const SizedBox(height: GlimgaSpace.sm),
          _SavedRow(
            suggestion: sug,
            strings: s,
            language: language,
            // Removing happens in the sheet ("Saved" toggles it off).
            onTap: () => unawaited(
              showSuggestionDetails(
                context,
                suggestion: sug,
                context: ctx,
                language: language,
                phraseHint: settings.showPhraseHints ? sug.phraseHint : null,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// A saved idea as a compact card: photo left, title and timing right.
class _SavedRow extends StatelessWidget {
  const _SavedRow({required this.suggestion, required this.strings, required this.language, required this.onTap});

  final Suggestion suggestion;
  final AppStrings strings;
  final AppLanguage language;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sug = suggestion;
    final title = sug.title.resolve(language);
    final meta = [if (sug.area.isNotEmpty) sug.area, cardTimeInfo(strings, sug)].join(' · ');
    return GlimgaCard(
      key: Key('saved-${sug.id}'),
      padding: const EdgeInsets.all(GlimgaSpace.sm),
      semanticLabel: '$title. $meta',
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(GlimgaRadius.md),
              child: SizedBox.square(
                dimension: 72,
                child: PlacePhotoView(
                  key: Key('saved-photo-${sug.id}'),
                  photo: sug.photo,
                  fallbackIcon: GlimgaIcons.category(sug.category),
                  height: 72,
                ),
              ),
            ),
            const SizedBox(width: GlimgaSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: GlimgaText.label, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: GlimgaSpace.xs),
                  Text(
                    meta,
                    style: GlimgaText.meta.copyWith(color: GlimgaColors.inkSoft),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: GlimgaSpace.xs),
            const Icon(GlimgaIcons.chevron, size: 22, color: GlimgaColors.inkSoft),
          ],
        ),
      ),
    );
  }
}

/// "About & privacy": what Glimga is, camera on the phone only, nothing
/// stored or sent, data sources and the open-source licences.
class AboutPage extends ConsumerWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final title = GlimgaText.navTitle;
    return GlimgaSubPage(
      title: s.aboutPrivacy,
      children: [
        Text(s.aboutWhat, style: GlimgaText.bodyLarge),
        const SizedBox(height: GlimgaSpace.md),
        Text(s.aboutBody, style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft)),
        const Separator(),
        SectionTitle(s.privacyTitle, style: title),
        InfoTip(icon: GlimgaIcons.camera, text: s.privacyCamera),
        const SizedBox(height: GlimgaSpace.md),
        Text(s.privacyNothingSent, style: GlimgaText.body),
        const SizedBox(height: GlimgaSpace.md),
        Text(s.privacyRouting, style: GlimgaText.body),
        const Separator(),
        SectionTitle(s.dataSourcesTitle, style: title),
        Text(s.dataSourcesBody, style: GlimgaText.body),
        const SizedBox(height: GlimgaSpace.md),
        MetaRow(icon: GlimgaIcons.info, text: s.weatherAttribution),
        const Separator(),
        GlimgaButton(
          label: s.openSourceLicences,
          kind: GlimgaButtonKind.secondary,
          onPressed: () => showLicensePage(context: context, applicationName: s.appName),
        ),
        const SizedBox(height: GlimgaSpace.md),
        GlimgaButton(
          label: s.showIntroAgain,
          icon: GlimgaIcons.replay,
          kind: GlimgaButtonKind.secondary,
          onPressed: () {
            unawaited(ref.read(settingsProvider.notifier).restartOnboarding());
            unawaited(Navigator.of(context).maybePop());
          },
        ),
      ],
    );
  }
}

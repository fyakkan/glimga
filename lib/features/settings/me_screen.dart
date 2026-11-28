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
import '../suggestions/glimmer_log.dart';
import '../suggestions/suggestions_controller.dart';
import '../suggestions/widgets/filters_panel.dart';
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
            ],
          ),
        ),
      ),
    );
  }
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
    final language = ref.watch(settingsProvider.select((x) => x.language));

    // Saved ids need content for their titles.
    if (saved.isNotEmpty && content == null) {
      return contentAsync.hasError
          ? ContentErrorBox(onRetry: () => ref.invalidate(contentProvider))
          : const Skeleton(key: Key('saved-loading'), child: SkeletonLines(lines: 2, lineHeight: 24));
    }

    final titles = <(String, String)>[];
    for (final id in saved) {
      final title = content?.placeById(id)?.name.resolve(language) ?? content?.eventById(id)?.name.resolve(language);
      if (title != null && title.isNotEmpty) titles.add((id, title));
    }

    if (titles.isEmpty) {
      return Text(s.noSavedPlans, style: GlimgaText.bodyLarge.copyWith(color: GlimgaColors.inkSoft));
    }
    return GlimgaMenuGroup(
      children: [
        for (final (id, title) in titles)
          Padding(
            padding: const EdgeInsets.fromLTRB(GlimgaSpace.lg, GlimgaSpace.sm, GlimgaSpace.sm, GlimgaSpace.sm),
            child: Row(
              children: [
                const IconTile(icon: GlimgaIcons.favorite, size: 40, background: GlimgaColors.glimmerSoft),
                const SizedBox(width: GlimgaSpace.md),
                Expanded(child: Text(title, style: GlimgaText.label)),
                GlimgaIconButton(
                  icon: GlimgaIcons.close,
                  label: '${s.remove}: $title',
                  onPressed: () => unawaited(ref.read(savedProvider.notifier).remove(id)),
                ),
              ],
            ),
          ),
      ],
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

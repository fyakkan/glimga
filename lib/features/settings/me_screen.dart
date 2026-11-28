import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/responsive.dart';
import '../../core/widgets/content_gate.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/models/common.dart';
import '../../data/providers.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import '../suggestions/glimmer_log.dart';
import '../suggestions/suggestions_controller.dart';
import 'settings_controller.dart';

/// Me tab: this week's glimmers, settings (language, from Munich, company),
/// saved ideas and about. Kit profile structure: titled sections separated
/// by hairlines, underlined tabs for the language.
class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    final sectionTitle = GlimgaText.navTitle;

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
              const Separator(),
              SectionTitle(s.languageLabel, style: sectionTitle),
              GlimgaTabs<AppLanguage>(
                items: const [(AppLanguage.de, 'Deutsch'), (AppLanguage.en, 'English')],
                selected: settings.language,
                onSelect: (l) => unawaited(controller.setLanguage(l)),
              ),
              const Separator(),
              GlimgaSwitchRow(
                icon: GlimgaIcons.local,
                title: s.fromMunichSetting,
                subtitle: s.fromMunichSettingHint,
                value: settings.isLocal,
                onChanged: (v) => unawaited(controller.setIsLocal(isLocal: v)),
              ),
              const Separator(),
              SectionTitle(s.usualCompany, style: sectionTitle),
              Wrap(
                spacing: GlimgaSpace.sm,
                runSpacing: GlimgaSpace.sm,
                children: [
                  GlimgaChip(
                    label: s.anyone,
                    icon: GlimgaIcons.anyone,
                    selected: settings.defaultCompany == null,
                    onTap: () => unawaited(controller.setDefaultCompany(null)),
                  ),
                  for (final c in Company.values)
                    GlimgaChip(
                      label: s.company(c),
                      icon: GlimgaIcons.company(c),
                      selected: settings.defaultCompany == c,
                      onTap: () => unawaited(controller.setDefaultCompany(c)),
                    ),
                ],
              ),
              const Separator(),
              SectionTitle(s.savedPlans, style: sectionTitle),
              const _SavedList(),
              const SizedBox(height: GlimgaSpace.xl),
              GlimgaButton(
                label: s.showIntroAgain,
                icon: GlimgaIcons.replay,
                kind: GlimgaButtonKind.secondary,
                onPressed: () {
                  unawaited(controller.restartOnboarding());
                },
              ),
              const Separator(),
              SectionTitle(s.aboutTitle, style: sectionTitle),
              Text(s.aboutBody, style: GlimgaText.body),
              const SizedBox(height: GlimgaSpace.md),
              MetaRow(icon: GlimgaIcons.info, text: s.weatherAttribution),
              Align(
                alignment: Alignment.centerLeft,
                child: GlimgaButton(
                  label: s.licenses,
                  kind: GlimgaButtonKind.link,
                  expand: false,
                  onPressed: () => showLicensePage(context: context, applicationName: s.appName),
                ),
              ),
            ],
          ),
        ),
      ),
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
      return Text(s.noSavedPlans, style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft));
    }
    return Column(
      children: [
        for (final (index, (id, title)) in titles.indexed) ...[
          if (index > 0) const Separator(vertical: GlimgaSpace.xs),
          Row(
            children: [
              const IconTile(icon: GlimgaIcons.favorite, size: 44, background: GlimgaColors.glimmerSoft),
              const SizedBox(width: GlimgaSpace.md),
              Expanded(child: Text(title, style: GlimgaText.label)),
              GlimgaIconButton(
                icon: GlimgaIcons.close,
                label: '${s.remove}: $title',
                onPressed: () => unawaited(ref.read(savedProvider.notifier).remove(id)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

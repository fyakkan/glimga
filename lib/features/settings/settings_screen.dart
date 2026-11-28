import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/responsive.dart';
import '../../core/theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../data/models/common.dart';
import '../../data/providers.dart';
import '../../l10n/app_strings.dart';
import '../suggestions/suggestions_controller.dart';
import 'settings_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    final gap = context.sectionGap;

    return Scaffold(
      appBar: AppBar(title: Text(s.settings)),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: gap * 2, top: 8),
          child: ResponsiveCenter(
            maxWidth: 640,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionTitle(s.languageLabel),
                ChoiceTile(
                  emoji: '🥨',
                  label: 'Deutsch',
                  selected: settings.language == AppLanguage.de,
                  onTap: () => unawaited(controller.setLanguage(AppLanguage.de)),
                ),
                const SizedBox(height: 12),
                ChoiceTile(
                  emoji: '🌍',
                  label: 'English',
                  selected: settings.language == AppLanguage.en,
                  onTap: () => unawaited(controller.setLanguage(AppLanguage.en)),
                ),
                SizedBox(height: gap),
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: MergeSemantics(
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: settings.isLocal,
                      onChanged: (v) => unawaited(controller.setIsLocal(isLocal: v)),
                      title: Text('🏔️ ${s.fromMunichSetting}', style: theme.textTheme.titleMedium),
                      subtitle: Text(s.fromMunichSettingHint, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.inkSoft)),
                    ),
                  ),
                ),
                SizedBox(height: gap),
                SectionTitle(s.usualCompany),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text('🤷 ${s.anyone}'),
                      selected: settings.defaultCompany == null,
                      onSelected: (_) => unawaited(controller.setDefaultCompany(null)),
                    ),
                    for (final c in Company.values)
                      ChoiceChip(
                        label: Text('${s.companyEmoji(c)} ${s.company(c)}'),
                        selected: settings.defaultCompany == c,
                        onSelected: (_) => unawaited(controller.setDefaultCompany(c)),
                      ),
                  ],
                ),
                SizedBox(height: gap),
                SectionTitle(s.savedPlans),
                const _SavedList(),
                SizedBox(height: gap),
                BigButton(
                  label: s.showIntroAgain,
                  outlined: true,
                  icon: Icons.replay_rounded,
                  onPressed: () {
                    unawaited(controller.restartOnboarding());
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                ),
                SizedBox(height: gap),
                SectionTitle(s.aboutTitle),
                AppCard(
                  color: AppColors.butter,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.aboutBody, style: theme.textTheme.bodyMedium),
                      const SizedBox(height: 12),
                      Text(s.weatherAttribution, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.inkSoft)),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () => showLicensePage(context: context, applicationName: s.appName),
                          child: Text(s.licenses),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SavedList extends ConsumerWidget {
  const _SavedList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final saved = ref.watch(savedProvider);
    final content = ref.watch(contentProvider).value;
    final language = ref.watch(settingsProvider.select((x) => x.language));

    final titles = <(String, String)>[];
    for (final id in saved) {
      final title = content?.placeById(id)?.name.resolve(language) ??
          content?.eventById(id)?.name.resolve(language);
      if (title != null && title.isNotEmpty) titles.add((id, title));
    }

    if (titles.isEmpty) {
      return AppCard(child: Text(s.noSavedPlans, style: theme.textTheme.bodyMedium));
    }
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      child: Column(
        children: [
          for (final (id, title) in titles)
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.favorite_rounded, color: AppColors.primary),
              title: Text(title, style: theme.textTheme.titleMedium),
              trailing: IconButton(
                tooltip: s.remove,
                icon: const Icon(Icons.close_rounded),
                onPressed: () => unawaited(ref.read(savedProvider.notifier).remove(id)),
              ),
            ),
        ],
      ),
    );
  }
}

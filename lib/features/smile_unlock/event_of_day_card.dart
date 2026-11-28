import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/links.dart';
import '../../core/widgets/content_gate.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import '../settings/settings_controller.dart';
import '../suggestions/widgets/suggestion_card.dart';
import 'surprise_state.dart';

/// Event of the day (or a place as fallback). Exact dates/times only for
/// verified events (handled by [SuggestionMeta]); the muenchen.de link only
/// when a URL exists. No popularity numbers anywhere.
class EventOfDayCard extends ConsumerWidget {
  const EventOfDayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    return ContentGate(
      loading: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(s.eventTitle),
          const SkeletonCard(key: Key('event-loading'), lines: 4),
        ],
      ),
      child: _buildPick(context, ref, s),
    );
  }

  Widget _buildPick(BuildContext context, WidgetRef ref, AppStrings s) {
    final pick = ref.watch(eventOfTheDayProvider);
    final settings = ref.watch(settingsProvider);
    if (pick == null) {
      return MessageView(icon: GlimgaIcons.empty, title: s.emptyTitle, body: s.emptyBody);
    }
    final sug = pick.suggestion;
    final language = settings.language;
    final description = sug.description.resolve(language);
    final url = sug.muenchenDeUrl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(pick.isEvent ? s.eventTitle : s.tipTitle),
        if (!pick.isEvent) ...[
          MetaRow(icon: GlimgaIcons.info, text: s.noEventToday),
          const SizedBox(height: GlimgaSpace.md),
        ],
        GlimgaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SuggestionCategoryRow(suggestion: sug, strings: s),
              const SizedBox(height: GlimgaSpace.md),
              Text(sug.title.resolve(language), style: GlimgaText.cardTitle),
              const SizedBox(height: GlimgaSpace.md),
              InfoTip(text: whyNowLine(s, pick.context, sug)),
              const SizedBox(height: GlimgaSpace.md),
              SuggestionMeta(suggestion: sug, strings: s),
              if (description.isNotEmpty) ...[
                const SizedBox(height: GlimgaSpace.md),
                Text(description, style: GlimgaText.body),
              ],
              if (url.isNotEmpty) ...[
                const SizedBox(height: GlimgaSpace.md),
                GlimgaButton(
                  label: s.moreOnMuenchenDe,
                  icon: GlimgaIcons.openLink,
                  kind: GlimgaButtonKind.secondary,
                  onPressed: () => unawaited(openExternalUrl(url)),
                ),
              ],
              GlimgaButton(
                label: s.moreInfo,
                icon: GlimgaIcons.info,
                kind: GlimgaButtonKind.link,
                expand: false,
                onPressed: () => unawaited(
                  showSuggestionDetails(
                    context,
                    suggestion: sug,
                    context: pick.context,
                    language: language,
                    phraseHint: settings.showPhraseHints ? sug.phraseHint : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

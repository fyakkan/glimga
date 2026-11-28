import 'package:flutter/material.dart';

import '../../../core/links.dart';
import '../../../core/sun.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/common.dart';
import '../../../l10n/app_strings.dart';
import '../engine/suggestion_models.dart';

String categoryEmoji(String category) => switch (category) {
      'park' => '🌳',
      'view' => '🏔️',
      'museum' => '🖼️',
      'market' => '🥨',
      'church' => '⛪',
      'water' => '🌊',
      'beergarden' => '🍺',
      'food' => '🥨',
      'christmas_market' => '🎄',
      'kids' => '🧸',
      'animals' => '🦒',
      'square' => '⛲',
      'festival' => '🎉',
      'ice_skating' => '⛸️',
      'swimming' => '🏊',
      'garden' => '🌷',
      _ => '✨',
    };

Color categoryTint(String category) => switch (category) {
      'park' || 'garden' => AppColors.mint,
      'water' || 'swimming' || 'view' => AppColors.sky,
      'museum' || 'church' => AppColors.lilac,
      'christmas_market' || 'ice_skating' => AppColors.rose,
      'festival' || 'beergarden' => AppColors.butter,
      _ => AppColors.peach,
    };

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

/// One suggestion. The body scrolls, so nothing overflows at large text
/// sizes or on small phones.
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

  /// -100 (left) .. 100 (right) while dragging, for the feedback overlay.
  final int swipeProgress;

  @override
  Widget build(BuildContext buildContext) {
    final s = AppStrings(language);
    final theme = Theme.of(buildContext);
    final sug = suggestion;
    final hint = phraseHint;
    final description = sug.description.resolve(language);
    final opens = sug.opensAt;
    final closes = sug.closesAt;

    final body = SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.surface, shape: BoxShape.circle),
                child: ExcludeSemantics(
                  child: Text(categoryEmoji(sug.category), style: const TextStyle(fontSize: 32)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  [s.categoryLabel(sug.category), if (sug.area.isNotEmpty) sug.area].join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(sug.title.resolve(language), style: theme.textTheme.headlineSmall),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(AppRadius.chip),
            ),
            child: Text(
              '💡 ${whyNowLine(s, context, sug)}',
              style: theme.textTheme.titleSmall,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              InfoPill(label: '⏱ ${s.durationLabel(sug.durationMinutes)}'),
              InfoPill(
                label: sug.free ? '🎉 ${s.free}' : s.paid,
                color: sug.free ? AppColors.glimmer : AppColors.surface,
              ),
              InfoPill(label: sug.indoor ? '🏠 ${s.indoor}' : '🌤️ ${s.outdoor}'),
              if (opens != null) InfoPill(label: '🕙 ${s.opensAt(opens.format())}')
              else if (closes != null && sug.kind == SuggestionKind.event)
                InfoPill(label: '🕙 ${s.openUntil(closes.format())}'),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(description, style: theme.textTheme.bodyMedium),
          ],
          if (hint != null) ...[
            const SizedBox(height: 14),
            _PhraseBox(hint: hint, language: language),
          ],
          if (!sug.verified) ...[
            const SizedBox(height: 10),
            Text('ⓘ ${s.notVerified}', style: theme.textTheme.bodySmall?.copyWith(color: AppColors.inkSoft)),
          ],
          if (sug.muenchenDeUrl.isNotEmpty) ...[
            const SizedBox(height: 14),
            _MuenchenDeButton(url: sug.muenchenDeUrl, label: s.moreOnMuenchenDe, failed: s.linkFailed),
          ],
        ],
      ),
    );

    final progress = swipeProgress.clamp(-100, 100) / 100;
    return Semantics(
      container: true,
      label: sug.title.resolve(language),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: categoryTint(sug.category),
          borderRadius: BorderRadius.circular(AppRadius.card),
          boxShadow: const [
            BoxShadow(color: Color(0x1F000000), blurRadius: 24, offset: Offset(0, 10)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: Stack(
            children: [
              Positioned.fill(child: body),
              if (progress.abs() > 0.05)
                Positioned(
                  top: 16,
                  left: progress > 0 ? 16 : null,
                  right: progress < 0 ? 16 : null,
                  child: Opacity(
                    opacity: progress.abs().clamp(0.0, 1.0),
                    child: _SwipeStamp(
                      label: progress > 0 ? '✓ ${s.illDoIt}' : '${s.nextCard} →',
                      color: progress > 0 ? AppColors.success : AppColors.blue,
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

class _PhraseBox extends StatelessWidget {
  const _PhraseBox({required this.hint, required this.language});

  final PhraseHint hint;
  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = AppStrings(language);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.butter,
        borderRadius: BorderRadius.circular(AppRadius.chip),
        border: Border.all(color: AppColors.glimmer, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('🗣️ ${s.bavarianHint}', style: theme.textTheme.bodySmall?.copyWith(color: AppColors.inkSoft)),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '„${hint.phrase}“', style: const TextStyle(fontWeight: FontWeight.w800)),
                TextSpan(text: ' = ${hint.meaning.resolve(language)}'),
              ],
            ),
            style: theme.textTheme.titleSmall,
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
    return OutlinedButton.icon(
      onPressed: () async {
        final messenger = ScaffoldMessenger.maybeOf(context);
        final ok = await openExternalUrl(url);
        if (!ok) messenger?.showSnackBar(SnackBar(content: Text(failed)));
      },
      icon: const Icon(Icons.open_in_new_rounded),
      label: Text(label),
    );
  }
}

class _SwipeStamp extends StatelessWidget {
  const _SwipeStamp({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white),
      ),
    );
  }
}

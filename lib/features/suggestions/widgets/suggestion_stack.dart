import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/glimga_widgets.dart';
import '../../../data/models/common.dart';
import '../../../data/models/content_items.dart';
import '../../../data/providers.dart';
import '../../../l10n/app_strings.dart';
import '../../../theme/glimga_icons.dart';
import '../../../theme/glimga_theme.dart';
import '../../settings/settings_controller.dart';
import '../engine/suggestion_models.dart';
import '../glimmer_log.dart';
import '../suggestions_controller.dart';
import 'suggestion_card.dart';

/// The swipe stack plus big "Next" / "I'll do it" buttons for people who
/// prefer tapping. Handles loading, empty and end-of-stack states.
class SuggestionStack extends ConsumerStatefulWidget {
  const SuggestionStack({super.key, required this.height});

  final double height;

  @override
  ConsumerState<SuggestionStack> createState() => _SuggestionStackState();
}

class _SuggestionStackState extends ConsumerState<SuggestionStack> {
  final CardSwiperController _controller = CardSwiperController();
  bool _finished = false;
  int _round = 0;
  String _signature = '';

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  void _restart() => setState(() {
        _finished = false;
        _round++;
      });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final async = ref.watch(suggestionsProvider);

    final Widget content = switch (async) {
      AsyncData(:final value) => _buildStack(context, s, value),
      AsyncError() => SizedBox(
          height: widget.height,
          child: MessageView(
            icon: GlimgaIcons.error,
            title: s.errorTitle,
            body: s.errorBody,
            actionLabel: s.retry,
            onAction: () => ref.invalidate(contentProvider),
          ),
        ),
      _ => SizedBox(height: widget.height, child: const LoadingView()),
    };

    return AnimatedSwitcher(
      duration: GlimgaMotion.standard,
      child: KeyedSubtree(key: ValueKey(async.runtimeType), child: content),
    );
  }

  Widget _stateCard(Widget child) => SizedBox(
        height: widget.height,
        child: GlimgaCard(child: child),
      );

  Widget _buildStack(BuildContext context, AppStrings s, SuggestionResult result) {
    final suggestions = result.suggestions;
    // New filters/weather/date -> new deck.
    final signature = suggestions.map((e) => e.id).join('|');
    if (signature != _signature) {
      _signature = signature;
      _finished = false;
    }

    if (suggestions.isEmpty) {
      return _stateCard(
        MessageView(
          icon: GlimgaIcons.empty,
          title: s.emptyTitle,
          body: s.emptyBody,
          actionLabel: s.resetFilters,
          onAction: () => ref.read(filtersProvider.notifier).reset(),
        ),
      );
    }

    if (_finished) {
      return _stateCard(
        MessageView(
          icon: GlimgaIcons.done,
          title: s.stackEndTitle,
          body: s.stackEndBody,
          actionLabel: s.startOver,
          onAction: _restart,
        ),
      );
    }

    final settings = ref.watch(settingsProvider);
    final phraseList = ref.watch(contentProvider).value?.phrases ?? const <Phrase>[];
    final language = settings.language;

    PhraseHint? hintFor(Suggestion sug) {
      if (!settings.showPhraseHints) return null;
      final own = sug.phraseHint;
      if (own != null) return own;
      if (phraseList.isEmpty) return null;
      final index = sug.id.codeUnits.fold<int>(0, (a, b) => a + b) % phraseList.length;
      return phraseList[index].asHint;
    }

    final count = suggestions.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: widget.height,
          child: CardSwiper(
            key: ValueKey('$signature#$_round'),
            controller: _controller,
            cardsCount: count,
            numberOfCardsDisplayed: math.min(3, count),
            isLoop: false,
            allowedSwipeDirection: const AllowedSwipeDirection.only(left: true, right: true),
            backCardOffset: const Offset(0, 14),
            scale: 0.95,
            padding: const EdgeInsets.only(bottom: 20),
            onSwipe: (previousIndex, currentIndex, direction) {
              if (previousIndex >= 0 && previousIndex < count && direction == CardSwiperDirection.right) {
                unawaited(ref.read(savedProvider.notifier).save(suggestions[previousIndex].id));
                unawaited(ref.read(glimmerLogProvider.notifier).record());
                showGlimgaToast(context, s.savedSnack, icon: GlimgaIcons.favorite);
              }
              return true;
            },
            onEnd: () {
              if (mounted) setState(() => _finished = true);
            },
            cardBuilder: (context, index, horizontalPercent, verticalPercent) {
              if (index < 0 || index >= count) return null;
              final sug = suggestions[index];
              return SuggestionCard(
                suggestion: sug,
                context: result.context,
                language: language,
                phraseHint: hintFor(sug),
                swipeProgress: horizontalPercent,
              );
            },
          ),
        ),
        Text(
          s.swipeHint,
          textAlign: TextAlign.center,
          style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft),
        ),
        const SizedBox(height: GlimgaSpace.md),
        Row(
          children: [
            Expanded(
              child: GlimgaButton(
                label: s.nextCard,
                icon: GlimgaIcons.skipCard,
                kind: GlimgaButtonKind.secondary,
                onPressed: () => _controller.swipe(CardSwiperDirection.left),
              ),
            ),
            const SizedBox(width: GlimgaSpace.md),
            Expanded(
              child: GlimgaButton(
                label: s.illDoIt,
                icon: GlimgaIcons.favorite,
                pill: false,
                onPressed: () => _controller.swipe(CardSwiperDirection.right),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

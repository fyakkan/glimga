import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/common.dart';
import '../../../data/models/content_items.dart';
import '../../../data/providers.dart';
import '../../../l10n/app_strings.dart';
import '../../settings/settings_controller.dart';
import '../engine/suggestion_models.dart';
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
      AsyncError() => MessageView(
          emoji: '🙈',
          title: s.errorTitle,
          body: s.errorBody,
          actionLabel: s.retry,
          onAction: () => ref.invalidate(contentProvider),
        ),
      _ => SizedBox(height: widget.height, child: const LoadingView()),
    };

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: KeyedSubtree(key: ValueKey(async.runtimeType), child: content),
    );
  }

  Widget _buildStack(BuildContext context, AppStrings s, SuggestionResult result) {
    final suggestions = result.suggestions;
    // New filters/weather/date -> new deck.
    final signature = suggestions.map((e) => e.id).join('|');
    if (signature != _signature) {
      _signature = signature;
      _finished = false;
    }

    if (suggestions.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: AppCard(
          color: AppColors.peach,
          child: MessageView(
            emoji: '🌙',
            title: s.emptyTitle,
            body: s.emptyBody,
            actionLabel: s.resetFilters,
            onAction: () => ref.read(filtersProvider.notifier).reset(),
          ),
        ),
      );
    }

    if (_finished) {
      return SizedBox(
        height: widget.height,
        child: AppCard(
          color: AppColors.butter,
          child: MessageView(
            emoji: '🎉',
            title: s.stackEndTitle,
            body: s.stackEndBody,
            actionLabel: s.startOver,
            onAction: _restart,
          ),
        ),
      );
    }

    final settings = ref.watch(settingsProvider);
    final phrases = ref.watch(contentProvider).value?.phrases ?? const <Phrase>[];
    final language = settings.language;

    PhraseHint? hintFor(Suggestion sug) {
      if (!settings.showPhraseHints) return null;
      final own = sug.phraseHint;
      if (own != null) return own;
      if (phrases.isEmpty) return null;
      final index = sug.id.codeUnits.fold<int>(0, (a, b) => a + b) % phrases.length;
      return phrases[index].asHint;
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
            backCardOffset: const Offset(0, 22),
            scale: 0.94,
            padding: const EdgeInsets.only(bottom: 28),
            onSwipe: (previousIndex, currentIndex, direction) {
              if (previousIndex >= 0 && previousIndex < count && direction == CardSwiperDirection.right) {
                unawaited(ref.read(savedProvider.notifier).save(suggestions[previousIndex].id));
                ScaffoldMessenger.maybeOf(context)
                  ?..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text(s.savedSnack), duration: const Duration(seconds: 2)));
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
        const SizedBox(height: 4),
        Text(
          s.swipeHint,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: BigButton(
                label: s.nextCard,
                icon: Icons.arrow_back_rounded,
                outlined: true,
                onPressed: () => _controller.swipe(CardSwiperDirection.left),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: BigButton(
                label: s.illDoIt,
                icon: Icons.favorite_rounded,
                onPressed: () => _controller.swipe(CardSwiperDirection.right),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

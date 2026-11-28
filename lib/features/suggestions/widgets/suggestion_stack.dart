import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/glimga_widgets.dart';
import '../../../core/widgets/skeleton.dart';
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
import '../swipe_hints.dart';
import 'suggestion_card.dart';

/// The swipe stack plus big "Next" / "I'll do it" buttons for people who
/// prefer tapping. Handles loading, empty and end-of-stack states.
class SuggestionStack extends ConsumerStatefulWidget {
  const SuggestionStack({super.key, required this.height});

  final double height;

  @override
  ConsumerState<SuggestionStack> createState() => _SuggestionStackState();
}

class _SuggestionStackState extends ConsumerState<SuggestionStack> with SingleTickerProviderStateMixin {
  final CardSwiperController _controller = CardSwiperController();
  bool _finished = false;
  int _round = 0;
  String _signature = '';

  /// Index of the card currently on top (for the peek animation).
  int _topIndex = 0;

  /// One-time "peek": short pause, then ~40 px left and back, right and back.
  // Created eagerly: a lazy controller would first be built in dispose()
  // when no card was ever shown (empty content), which is unsafe.
  late final AnimationController _peek;
  late final Animation<double> _peekOffset = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(0), weight: 20),
    TweenSequenceItem(tween: Tween<double>(begin: 0, end: -40).chain(CurveTween(curve: Curves.easeOut)), weight: 20),
    TweenSequenceItem(tween: Tween<double>(begin: -40, end: 0).chain(CurveTween(curve: Curves.easeInOut)), weight: 20),
    TweenSequenceItem(tween: Tween<double>(begin: 0, end: 40).chain(CurveTween(curve: Curves.easeOut)), weight: 20),
    TweenSequenceItem(tween: Tween<double>(begin: 40, end: 0).chain(CurveTween(curve: Curves.easeInOut)), weight: 20),
  ]).animate(_peek);
  bool _peekScheduled = false;

  @override
  void initState() {
    super.initState();
    _peek = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
  }

  @override
  void dispose() {
    _peek.dispose();
    unawaited(_controller.dispose());
    super.dispose();
  }

  void _restart() => setState(() {
        _finished = false;
        _topIndex = 0;
        _round++;
      });

  void _maybePeek(SwipeHints hints) {
    if (hints.peekDone || _peekScheduled) return;
    _peekScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(swipeHintsProvider.notifier).markPeekDone());
      final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (!reduceMotion) unawaited(_peek.forward(from: 0));
    });
  }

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
      _ => SkeletonCard(
          key: const Key('deck-loading'),
          height: widget.height,
          imageHeight: cardPhotoHeight(widget.height, hasPhoto: true),
        ),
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
      _topIndex = 0;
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

    final hints = ref.watch(swipeHintsProvider);
    // Demo switch "reset swipe hint" makes the peek play again.
    ref.listen(swipeHintsProvider, (prev, next) {
      if (prev?.peekDone == true && !next.peekDone) _peekScheduled = false;
    });
    _maybePeek(hints);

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
            // Visible deck: the next cards peek out below, slightly smaller.
            backCardOffset: const Offset(0, 18),
            scale: 0.94,
            // Gentle tilt while dragging.
            maxAngle: 12,
            padding: const EdgeInsets.only(bottom: 40),
            onSwipe: (previousIndex, currentIndex, direction) {
              _topIndex = currentIndex ?? 0;
              unawaited(ref.read(swipeHintsProvider.notifier).markHintDone());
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
              Widget card(int progress) => SuggestionCard(
                    suggestion: sug,
                    context: result.context,
                    language: language,
                    phraseHint: hintFor(sug),
                    swipeProgress: progress,
                  );
              if (index != _topIndex || horizontalPercent != 0) return card(horizontalPercent);
              // Top card at rest: apply the one-time peek (and preview the
              // "Next" / "I'll do it" labels while it moves).
              return AnimatedBuilder(
                animation: _peekOffset,
                builder: (context, _) {
                  final dx = _peekOffset.value;
                  return Transform.translate(
                    offset: Offset(dx, 0),
                    child: Transform.rotate(
                      angle: dx / 40 * 0.035,
                      child: card((dx / 40 * 70).round()),
                    ),
                  );
                },
              );
            },
          ),
        ),
        // First-use hint; hides after the first swipe or button use.
        if (!hints.hintDone) ...[
          Text(
            s.swipeHintFirst,
            textAlign: TextAlign.center,
            style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft),
          ),
          const SizedBox(height: GlimgaSpace.sm),
        ],
        const SizedBox(height: GlimgaSpace.xs),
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

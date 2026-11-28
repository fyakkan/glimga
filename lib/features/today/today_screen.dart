import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/responsive.dart';
import '../../core/widgets/glimga_confetti.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../theme/glimga_theme.dart';
import '../bingo/bingo_card.dart';
import '../good_news/good_news_card.dart';
import '../mission/mission_card.dart';
import '../seasonal/christmas_theme.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../smile_unlock/surprise_state.dart';
import '../suggestions/suggestions_controller.dart';
import '../suggestions/widgets/filters_panel.dart';
import '../suggestions/widgets/suggestion_stack.dart';
import 'weather_controller.dart';
import 'widgets/weather_header.dart';

/// Today tab: greeting + weather, one-at-a-time suggestions and filters.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> with WidgetsBindingObserver {
  final GlobalKey _headerKey = GlobalKey();
  double? _headerHeight;
  bool _measureScheduled = false;

  /// Measures the weather header after layout so the deck can take exactly
  /// the rest of the screen (text scale, language and weather text all
  /// change its height).
  void _scheduleMeasure() {
    if (_measureScheduled) return;
    _measureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureScheduled = false;
      if (!mounted) return;
      double? heightOf(GlobalKey key) {
        final box = key.currentContext?.findRenderObject();
        return box is RenderBox && box.hasSize ? box.size.height : null;
      }

      final header = heightOf(_headerKey);
      bool changed(double? a, double? b) => a != null && (b == null || (a - b).abs() > 1);
      if (changed(header, _headerHeight)) {
        setState(() => _headerHeight = header ?? _headerHeight);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refresh());
  }

  Future<void> _refresh() async {
    ref.read(nowProvider.notifier).refresh();
    await ref.read(weatherProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final gap = context.sectionGap;
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    // No Scaffold here: the app shell owns it (bottom bar / rail).
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Decide on the space we actually get (next to the rail on tablets).
          final wide = constraints.maxWidth >= Breakpoints.medium;
          final viewHeight = constraints.maxHeight;
          // The deck (card + hint + Next / "I'll do it") fills the screen
          // below the header, so the buttons are always visible without
          // scrolling: the card shrinks, never the buttons. The header
          // height is measured after the first frame (estimated before).
          // Christmas: room for the baubles hanging from the top edge.
          final topBar = GlimgaSpace.lg + (ref.watch(christmasThemeProvider) ? christmasBaubleBand : 0);
          final header = _headerHeight ?? 150 * textScale.clamp(1.0, 1.8);
          final stackHeight = wide
              ? (viewHeight - topBar - GlimgaSpace.sm - gap).clamp(480.0, 780.0)
              : (viewHeight - topBar - GlimgaSpace.sm - header - gap * 2).clamp(260.0, 700.0);
          _scheduleMeasure();

          final stack = SuggestionStack(height: stackHeight);

          final Widget body = wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // A sensible card width: photos are never stretched.
                    Expanded(
                      flex: 6,
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: FadeSlideIn(child: stack),
                        ),
                      ),
                    ),
                    SizedBox(width: context.gutter * 1.5),
                    const Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FadeSlideIn(
                            delay: Duration(milliseconds: 60),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: WeatherHeader()),
                                SizedBox(width: GlimgaSpace.md),
                                FiltersButton(),
                              ],
                            ),
                          ),
                          SizedBox(height: GlimgaSpace.xl),
                          FadeSlideIn(delay: Duration(milliseconds: 90), child: MissionCard()),
                          Separator(),
                          FadeSlideIn(delay: Duration(milliseconds: 150), child: GoodNewsCard()),
                          Separator(),
                          _TodayBingo(),
                        ],
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Re-measured whenever the header changes size (e.g. the
                    // "offline" line appears after the weather loaded).
                    NotificationListener<SizeChangedLayoutNotification>(
                      onNotification: (_) {
                        _scheduleMeasure();
                        return true;
                      },
                      child: SizeChangedLayoutNotifier(
                        child: FadeSlideIn(
                          child: KeyedSubtree(
                            key: _headerKey,
                            // Filters sit top right, next to the greeting.
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: WeatherHeader()),
                                SizedBox(width: GlimgaSpace.md),
                                FiltersButton(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: gap),
                    FadeSlideIn(delay: const Duration(milliseconds: 60), child: stack),
                    SizedBox(height: gap),
                    const FadeSlideIn(delay: Duration(milliseconds: 90), child: MissionCard()),
                    const Separator(),
                    const FadeSlideIn(delay: Duration(milliseconds: 150), child: GoodNewsCard()),
                    const Separator(),
                    const _TodayBingo(),
                  ],
                );

          return CustomScrollView(
            slivers: [
              CupertinoSliverRefreshControl(onRefresh: _refresh),
              SliverToBoxAdapter(
                child: ResponsiveCenter(
                  maxWidth: wide ? 1200 : 640,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: gap * 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: topBar),
                        const SizedBox(height: GlimgaSpace.sm),
                        body,
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Bingo of the day (moved here from the Surprise tab), with its own
/// confetti for a full line or card.
class _TodayBingo extends StatefulWidget {
  const _TodayBingo();

  @override
  State<_TodayBingo> createState() => _TodayBingoState();
}

class _TodayBingoState extends State<_TodayBingo> {
  final _confetti = GlimgaConfettiController();

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  void _celebrate(BingoCelebration c) {
    final s = AppStrings.of(context);
    final full = c == BingoCelebration.fullCard;
    _confetti.burst(full ? 1 : 0.5);
    showGlimgaToast(context, full ? s.bingoFull : s.bingoLine, icon: GlimgaIcons.sparkle);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        FadeSlideIn(delay: const Duration(milliseconds: 180), child: BingoCardView(onCelebrate: _celebrate)),
        Positioned(left: 0, right: 0, top: 0, child: GlimgaConfetti(controller: _confetti)),
      ],
    );
  }
}

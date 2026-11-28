import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/responsive.dart';
import '../../core/widgets/glimga_pressable.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_theme.dart';
import '../good_news/good_news_card.dart';
import '../mission/mission_card.dart';
import '../suggestions/suggestions_controller.dart';
import '../suggestions/widgets/filters_panel.dart';
import '../suggestions/widgets/suggestion_stack.dart';
import 'weather_controller.dart';
import 'widgets/demo_sheet.dart';
import 'widgets/weather_header.dart';

/// Today tab: greeting + weather, one-at-a-time suggestions and filters.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> with WidgetsBindingObserver {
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
          // Keep Next / "I'll do it" visible without scrolling: on phones the
          // header sits above the card, on tablets it moves to the right
          // column so the card can use almost the full height.
          final cardHeight = wide
              ? (viewHeight - 240).clamp(360.0, 640.0)
              // Header + buttons need ~330 dp at 1.0x and ~490 dp at 1.3x.
              : (viewHeight - (330 + 530 * (textScale.clamp(1.0, 1.3) - 1))).clamp(300.0, 540.0);

          final stack = SuggestionStack(height: cardHeight);

          final Widget body = wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: FadeSlideIn(child: stack)),
                    SizedBox(width: context.gutter * 1.5),
                    const Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FadeSlideIn(delay: Duration(milliseconds: 60), child: WeatherHeader()),
                          SizedBox(height: GlimgaSpace.xl),
                          FadeSlideIn(delay: Duration(milliseconds: 90), child: MissionCard()),
                          Separator(),
                          FadeSlideIn(delay: Duration(milliseconds: 120), child: FiltersPanel()),
                          Separator(),
                          FadeSlideIn(delay: Duration(milliseconds: 150), child: GoodNewsCard()),
                        ],
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const FadeSlideIn(child: WeatherHeader()),
                    SizedBox(height: gap),
                    FadeSlideIn(delay: const Duration(milliseconds: 60), child: stack),
                    SizedBox(height: gap),
                    const FadeSlideIn(delay: Duration(milliseconds: 90), child: MissionCard()),
                    const Separator(),
                    const FadeSlideIn(delay: Duration(milliseconds: 120), child: FiltersPanel()),
                    const Separator(),
                    const FadeSlideIn(delay: Duration(milliseconds: 150), child: GoodNewsCard()),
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
                        const _TopBar(),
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

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return SizedBox(
      height: 64,
      child: Row(
        children: [
          // Long-press the wordmark for the hidden demo switch.
          GlimgaPressable(
            onLongPress: () => unawaited(showDemoSheet(context)),
            semanticLabel: s.appName,
            scale: false,
            child: const Align(alignment: Alignment.centerLeft, child: GlimgaWordmark()),
          ),
        ],
      ),
    );
  }
}

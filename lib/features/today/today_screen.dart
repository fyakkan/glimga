import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/responsive.dart';
import '../../core/widgets/glimga_pressable.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import '../settings/settings_screen.dart';
import '../suggestions/suggestions_controller.dart';
import '../suggestions/widgets/filters_panel.dart';
import '../suggestions/widgets/suggestion_stack.dart';
import 'weather_controller.dart';
import 'widgets/demo_sheet.dart';
import 'widgets/more_today.dart';
import 'widgets/weather_header.dart';

/// Home screen: greeting + weather, one-at-a-time suggestions, filters and
/// entry points for the daily extras. No bottom navigation (no other tabs
/// exist yet).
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
    final size = context.windowSize;
    final gap = context.sectionGap;
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = size != WindowSize.compact;
            final viewHeight = constraints.maxHeight;
            // Keep Next / "I'll do it" visible without scrolling: on phones
            // the header sits above the card, on tablets it moves to the
            // right column so the card can use almost the full height.
            final cardHeight = wide
                ? (viewHeight - 240).clamp(360.0, 640.0)
                : (viewHeight - 400 * textScale.clamp(1.0, 1.3)).clamp(320.0, 520.0);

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
                            Separator(),
                            FadeSlideIn(delay: Duration(milliseconds: 120), child: FiltersPanel()),
                            Separator(),
                            MoreToday(),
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
                      const Separator(),
                      const FadeSlideIn(delay: Duration(milliseconds: 120), child: FiltersPanel()),
                      const Separator(),
                      const MoreToday(),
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
                          _TopBar(onSettings: () => _openSettings(context)),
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
      ),
    );
  }

  void _openSettings(BuildContext context) {
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onSettings});

  final VoidCallback onSettings;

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
          const Spacer(),
          GlimgaIconButton(icon: GlimgaIcons.settings, label: s.settings, onPressed: onSettings),
        ],
      ),
    );
  }
}

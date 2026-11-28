import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/responsive.dart';
import '../../core/theme.dart';
import '../../core/widgets/animations.dart';
import '../../l10n/app_strings.dart';
import '../settings/settings_screen.dart';
import '../suggestions/suggestions_controller.dart';
import '../suggestions/widgets/filters_panel.dart';
import '../suggestions/widgets/suggestion_stack.dart';
import 'weather_controller.dart';
import 'widgets/demo_sheet.dart';
import 'widgets/more_today.dart';
import 'widgets/weather_header.dart';

/// Home screen: greeting + weather, one-at-a-time suggestions, filters and
/// entry points for the daily extras.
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

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          color: AppColors.primary,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = size != WindowSize.compact;
              final viewHeight = constraints.maxHeight;
              // The card should feel big but leave room for the buttons.
              final cardHeight = wide
                  ? (viewHeight - 260).clamp(380.0, 620.0)
                  : (viewHeight * 0.58).clamp(360.0, 560.0);

              final header = _TopBar(onSettings: () => _openSettings(context));
              final stack = SuggestionStack(height: cardHeight);

              final Widget body = wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 6,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const FadeSlideIn(child: WeatherHeader()),
                              SizedBox(height: gap),
                              FadeSlideIn(delay: const Duration(milliseconds: 80), child: stack),
                            ],
                          ),
                        ),
                        SizedBox(width: gap),
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const FadeSlideIn(delay: Duration(milliseconds: 120), child: FiltersPanel()),
                              SizedBox(height: gap),
                              const MoreToday(),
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
                        FadeSlideIn(delay: const Duration(milliseconds: 80), child: stack),
                        SizedBox(height: gap),
                        const FadeSlideIn(delay: Duration(milliseconds: 120), child: FiltersPanel()),
                        SizedBox(height: gap),
                        const MoreToday(),
                      ],
                    );

              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(bottom: gap * 2),
                child: ResponsiveCenter(
                  maxWidth: wide ? 1200 : 640,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [header, SizedBox(height: gap / 2), body],
                  ),
                ),
              );
            },
          ),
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
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              // Long-press the logo for the hidden demo switch.
              child: GestureDetector(
                onLongPress: () => unawaited(showDemoSheet(context)),
                child: Semantics(
                  label: s.appName,
                  header: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Glimga ✨',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppColors.primary),
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: s.settings,
            iconSize: 30,
            style: IconButton.styleFrom(minimumSize: const Size(56, 56)),
            onPressed: onSettings,
            icon: const Icon(Icons.settings_rounded),
          ),
        ],
      ),
    );
  }
}

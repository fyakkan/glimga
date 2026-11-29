import 'package:flutter/material.dart';

import '../../core/responsive.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../glimmer_walk/walk_screen.dart';
import '../seasonal/christmas_theme.dart';
import '../settings/me_screen.dart';
import '../smile_unlock/surprise_screen.dart';
import '../today/today_screen.dart';
import 'glimga_nav.dart';
import 'shell_scope.dart';

export 'shell_scope.dart';

/// Four tabs: bottom bar on phones, navigation rail on tablets (>= 600 dp).
/// IndexedStack keeps each tab's scroll position and state.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  ShellTab _tab = ShellTab.today;

  void _select(int index) {
    final tab = ShellTab.values[index];
    if (tab != _tab) setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final items = [
      GlimgaNavItem(icon: GlimgaIcons.tabToday, selectedIcon: GlimgaIcons.tabTodaySelected, label: s.tabToday),
      GlimgaNavItem(icon: GlimgaIcons.tabSurprise, selectedIcon: GlimgaIcons.tabSurpriseSelected, label: s.tabSurprise),
      GlimgaNavItem(icon: GlimgaIcons.tabWalk, selectedIcon: GlimgaIcons.tabWalkSelected, label: s.tabWalk),
      GlimgaNavItem(icon: GlimgaIcons.tabMe, selectedIcon: GlimgaIcons.tabMeSelected, label: s.tabMe),
    ];
    final useRail = MediaQuery.sizeOf(context).width >= Breakpoints.medium;

    final pages = IndexedStack(
      index: _tab.index,
      children: [
        for (final tab in ShellTab.values)
          // Pause tickers (animations, confetti) on hidden tabs.
          TickerMode(
            enabled: tab == _tab,
            child: switch (tab) {
              ShellTab.today => const TodayScreen(),
              ShellTab.surprise => const SurpriseScreen(),
              ShellTab.walk => const WalkScreen(),
              ShellTab.me => const MeScreen(),
            },
          ),
      ],
    );

    return ShellTabScope(
      current: _tab,
      onSelect: (tab) => _select(tab.index),
      child: Scaffold(
        // Same structure in both layouts (only the rail comes and goes), so
        // the pages are never re-created when the width changes, e.g. on
        // the first frames of a cold start or when rotating a tablet.
        body: Row(
          // Full-height rail, items at the top.
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (useRail)
              GlimgaNavRail(
                key: const ValueKey('rail'),
                items: items,
                selected: _tab.index,
                onSelect: _select,
              ),
            Expanded(
              key: const ValueKey('pages'),
              child: Stack(
                children: [
                  // Seasonal decoration behind every tab (nothing outside
                  // the season); baubles hang on Today only.
                  Positioned.fill(child: ChristmasBackdrop(baubles: _tab == ShellTab.today)),
                  pages,
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar:
            useRail ? null : GlimgaBottomBar(items: items, selected: _tab.index, onSelect: _select),
      ),
    );
  }
}

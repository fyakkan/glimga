import 'package:flutter/material.dart';

import '../../core/responsive.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../glimmer_walk/walk_screen.dart';
import '../settings/me_screen.dart';
import '../smile_unlock/surprise_screen.dart';
import '../today/today_screen.dart';
import 'glimga_nav.dart';

enum ShellTab { today, surprise, walk, me }

/// Tells a tab whether it is the visible one (e.g. so the camera only runs
/// on the Surprise tab while it is shown).
class ShellTabScope extends InheritedWidget {
  const ShellTabScope({super.key, required this.current, required super.child});

  final ShellTab current;

  static ShellTab? currentOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellTabScope>()?.current;

  static bool isActive(BuildContext context, ShellTab tab) {
    final current = currentOf(context);
    // Outside a shell (e.g. tests of a single screen) treat as active.
    return current == null || current == tab;
  }

  @override
  bool updateShouldNotify(ShellTabScope oldWidget) => oldWidget.current != current;
}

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
      GlimgaNavItem(icon: GlimgaIcons.tabToday, label: s.tabToday),
      GlimgaNavItem(icon: GlimgaIcons.tabSurprise, label: s.tabSurprise),
      GlimgaNavItem(icon: GlimgaIcons.tabWalk, label: s.tabWalk),
      GlimgaNavItem(icon: GlimgaIcons.tabMe, label: s.tabMe),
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
      child: Scaffold(
        body: useRail
            ? Row(
                children: [
                  GlimgaNavRail(items: items, selected: _tab.index, onSelect: _select),
                  Expanded(child: pages),
                ],
              )
            : pages,
        bottomNavigationBar:
            useRail ? null : GlimgaBottomBar(items: items, selected: _tab.index, onSelect: _select),
      ),
    );
  }
}

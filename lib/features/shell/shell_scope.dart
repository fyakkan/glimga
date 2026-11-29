import 'package:flutter/widgets.dart';

enum ShellTab { today, surprise, walk, me }

/// Tells a tab whether it is the visible one (e.g. so the camera only runs
/// on the Surprise tab while it is shown).
class ShellTabScope extends InheritedWidget {
  const ShellTabScope({super.key, required this.current, required super.child, this.onSelect});

  final ShellTab current;

  /// Switches the visible tab (null outside the shell).
  final ValueChanged<ShellTab>? onSelect;

  /// Jumps to [tab] (no-op outside the shell).
  static void select(BuildContext context, ShellTab tab) =>
      context.getInheritedWidgetOfExactType<ShellTabScope>()?.onSelect?.call(tab);

  static ShellTab? currentOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellTabScope>()?.current;

  /// Outside a shell (e.g. a test of a single screen) every tab is active.
  static bool isActive(BuildContext context, ShellTab tab) {
    final current = currentOf(context);
    return current == null || current == tab;
  }

  @override
  bool updateShouldNotify(ShellTabScope oldWidget) => oldWidget.current != current;
}

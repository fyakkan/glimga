import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import 'glimga_widgets.dart';

/// Shows [loading] while the bundled content loads, a calm error with
/// "Try again" if it failed, and [child] once it is there. Content loading
/// normally never fails (broken files become empty lists), but no screen
/// should ever be blank or stuck.
class ContentGate extends ConsumerWidget {
  const ContentGate({super.key, required this.loading, required this.child, this.showError = true});

  final Widget loading;
  final Widget child;

  /// False for small extras whose error is already shown elsewhere.
  final bool showError;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(contentProvider);
    return switch (content) {
      AsyncData() => child,
      AsyncError() when showError => ContentErrorBox(onRetry: () => ref.invalidate(contentProvider)),
      AsyncError() => const SizedBox.shrink(),
      _ => loading,
    };
  }
}

/// Compact error block for a section (not a whole screen).
class ContentErrorBox extends StatelessWidget {
  const ContentErrorBox({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return GlimgaCard(
      key: const Key('content-error'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MetaRow(icon: GlimgaIcons.error, text: s.errorBody),
          const SizedBox(height: GlimgaSpace.md),
          GlimgaButton(label: s.retry, icon: GlimgaIcons.replay, kind: GlimgaButtonKind.secondary, onPressed: onRetry),
        ],
      ),
    );
  }
}

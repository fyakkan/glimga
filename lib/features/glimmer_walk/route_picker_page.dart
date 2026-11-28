import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/responsive.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/providers.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import '../settings/settings_controller.dart';
import 'glimmer_walk_page.dart';
import 'walk_state.dart';

Future<void> openRoutePicker(BuildContext context) =>
    Navigator.of(context).push<void>(CupertinoPageRoute(builder: (_) => const RoutePickerPage()));

/// Walk mode A: pick a destination from a few big buttons (no typing).
class RoutePickerPage extends ConsumerWidget {
  const RoutePickerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final routes = ref.watch(routesProvider);
    final language = ref.watch(settingsProvider.select((st) => st.language));

    final Widget list = switch (routes) {
      AsyncData(:final value) when value.isEmpty =>
        MessageView(icon: GlimgaIcons.route, title: s.routesNone, body: s.walkNoneBody),
      AsyncData(:final value) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final r in value) ...[
              _DestinationButton(
                key: Key('route-${r.walk.id}'),
                title: r.walk.title.resolve(language),
                subtitle: s.routeMeta(r.walk.durationMinutes, r.stops.length),
                onTap: () => unawaited(openRoute(context, r)),
              ),
              const SizedBox(height: GlimgaSpace.md),
            ],
          ],
        ),
      AsyncError() => MessageView(
          icon: GlimgaIcons.error,
          title: s.errorTitle,
          body: s.errorBody,
          actionLabel: s.retry,
          onAction: () => ref.invalidate(contentProvider),
        ),
      _ => Skeleton(
          key: const Key('routes-loading'),
          child: Column(
            children: [
              for (var i = 0; i < 3; i++) ...[
                const SkeletonBox(height: 88, radius: GlimgaRadius.md),
                const SizedBox(height: GlimgaSpace.md),
              ],
            ],
          ),
        ),
    };

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: context.gutter - GlimgaSpace.sm),
              child: Row(
                children: [
                  GlimgaIconButton(
                    icon: GlimgaIcons.back,
                    label: s.back,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: GlimgaSpace.xs),
                  Expanded(child: Text(s.walkGoSomewhere, style: GlimgaText.navTitle)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(top: GlimgaSpace.lg, bottom: GlimgaSpace.xxxl),
                children: [
                  ResponsiveCenter(
                    maxWidth: 560,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(header: true, child: Text(s.routeQuestion, style: GlimgaText.headline)),
                        const SizedBox(height: GlimgaSpace.md),
                        Text(s.routeIntro, style: GlimgaText.bodyLarge),
                        const SizedBox(height: GlimgaSpace.xl),
                        list,
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One big destination button (>= 56 dp, wraps at large text).
class _DestinationButton extends StatelessWidget {
  const _DestinationButton({super.key, required this.title, required this.subtitle, required this.onTap});

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlimgaCard(
      onTap: onTap,
      semanticLabel: '$title. $subtitle',
      child: Row(
        children: [
          const IconTile(icon: GlimgaIcons.route, size: 56, background: GlimgaColors.glimmer),
          const SizedBox(width: GlimgaSpace.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GlimgaText.cardTitle),
                const SizedBox(height: GlimgaSpace.xs),
                Text(subtitle, style: GlimgaText.body.copyWith(color: GlimgaColors.inkSoft)),
              ],
            ),
          ),
          const SizedBox(width: GlimgaSpace.sm),
          const Icon(GlimgaIcons.next, color: GlimgaColors.ink),
        ],
      ),
    );
  }
}

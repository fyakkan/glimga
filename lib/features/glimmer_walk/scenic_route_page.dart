import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/links.dart';
import '../../core/responsive.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/models/common.dart';
import '../../data/models/content_items.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import '../settings/settings_controller.dart';
import 'glimmer_walk_page.dart';
import 'scenic_routing.dart';
import 'walk_state.dart';

Future<void> openScenicRoute(BuildContext context, RouteRequest request) => Navigator.of(context)
    .push<void>(CupertinoPageRoute(builder: (_) => ScenicRoutePage(request: request)));

/// The beautiful way from the start to any destination, routed at runtime
/// (OSRM foot on OpenStreetMap data), cached in memory per route.
class ScenicRoutePage extends ConsumerWidget {
  const ScenicRoutePage({super.key, required this.request});

  final RouteRequest request;

  /// Direct Google Maps walking directions (fallback when routing fails).
  Future<void> _openDirect(BuildContext context) async {
    final failed = AppStrings.of(context).walkMapsFailed;
    final ok = await openFirstAvailable([googleMapsWalkingTo(request.end)]);
    if (!ok && context.mounted) showGlimgaToast(context, failed, icon: GlimgaIcons.info);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final language = ref.watch(settingsProvider.select((st) => st.language));
    final async = ref.watch(scenicRouteProvider(request));

    final List<Widget> body = switch (async) {
      AsyncData(:final value) => _route(context, s, language, value),
      AsyncError() => [
          MessageView(
            key: const Key('scenic-error'),
            icon: GlimgaIcons.offline,
            title: s.errorTitle,
            body: s.routeFailed,
            actionLabel: s.retry,
            onAction: () => ref.invalidate(scenicRouteProvider(request)),
          ),
          const SizedBox(height: GlimgaSpace.md),
          GlimgaButton(
            key: const Key('scenic-open-direct'),
            label: s.openMapsDirect,
            icon: GlimgaIcons.directions,
            kind: GlimgaButtonKind.secondary,
            onPressed: () => unawaited(_openDirect(context)),
          ),
        ],
      _ => [
          MetaRow(icon: GlimgaIcons.route, text: s.findingRoute),
          const SizedBox(height: GlimgaSpace.md),
          const Skeleton(
            key: Key('scenic-loading'),
            child: Column(
              children: [
                SkeletonBox(height: 56, radius: GlimgaRadius.md),
                SizedBox(height: GlimgaSpace.md),
                SkeletonBox(height: 300, radius: GlimgaRadius.md),
              ],
            ),
          ),
        ],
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
                padding: const EdgeInsets.only(top: GlimgaSpace.sm, bottom: GlimgaSpace.xxxl),
                children: [
                  ResponsiveCenter(
                    maxWidth: 640,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(s.routeTo(request.endName), style: GlimgaText.headline),
                        ),
                        const SizedBox(height: GlimgaSpace.md),
                        ...body,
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

  List<Widget> _route(BuildContext context, AppStrings s, AppLanguage language, ScenicRoute route) {
    // "via Englischer Garten, Isar" – each area once.
    final viaNames = <String>[];
    for (final p in route.via) {
      final name = p.via.resolve(language);
      if (!viaNames.contains(name)) viaNames.add(name);
    }
    final stops = [
      for (final p in route.via) WalkStop(name: p.name, lat: p.point.latitude, lon: p.point.longitude),
      WalkStop(
        name: LocalizedText.same(request.endName),
        lat: request.end.latitude,
        lon: request.end.longitude,
      ),
    ];
    final resolved = ResolvedWalk(
      walk: GlimmerWalk(
        id: 'runtime',
        title: LocalizedText.same(request.endName),
        stops: stops,
        distanceMeters: route.distanceMeters.round(),
        durationMinutes: route.minutes,
      ),
      stops: [for (final st in stops) ResolvedStop(stop: st, point: LatLng(st.lat ?? 0, st.lon ?? 0))],
      path: route.path,
    );
    final hours = (route.minutes / 60).toStringAsFixed(1);

    Future<void> startInMaps() async {
      final failed = s.walkMapsFailed;
      // Coordinates for every stop: scenic points have no checked Maps name.
      final ok = await openFirstAvailable([
        googleMapsWalkingRoute([for (final st in resolved.stops) st.point]),
      ]);
      if (!ok && context.mounted) showGlimgaToast(context, failed, icon: GlimgaIcons.info);
    }

    return [
      InfoTip(
        key: const Key('scenic-via'),
        icon: route.via.isEmpty ? GlimgaIcons.route : GlimgaIcons.walkType(route.via.first.type),
        text: route.via.isEmpty ? s.noGreenDetour : s.beautifulWay(viaNames.join(', ')),
      ),
      const SizedBox(height: GlimgaSpace.md),
      MetaRow(icon: GlimgaIcons.walk, text: s.walkLength(route.distanceMeters.round(), route.minutes)),
      if (route.distanceMeters > 8000) ...[
        const SizedBox(height: GlimgaSpace.md),
        InfoTip(key: const Key('scenic-long'), icon: GlimgaIcons.info, text: s.longWalk(hours.replaceAll('.', s.localeName.startsWith('de') ? ',' : '.'))),
      ],
      const SizedBox(height: GlimgaSpace.lg),
      GlimgaButton(
        key: const Key('scenic-start-google-maps'),
        label: s.walkStartInGoogleMaps,
        icon: GlimgaIcons.route,
        onPressed: () => unawaited(startInMaps()),
      ),
      const SizedBox(height: GlimgaSpace.xs),
      Text(
        s.walkStartInGoogleMapsSub,
        textAlign: TextAlign.center,
        style: GlimgaText.meta.copyWith(color: GlimgaColors.inkSoft),
      ),
      const SizedBox(height: GlimgaSpace.lg),
      SizedBox(height: 340, child: WalkMap(key: ValueKey('scenic-map-${request.hashCode}'), walk: resolved)),
      const SizedBox(height: GlimgaSpace.lg),
      for (final (i, st) in resolved.stops.indexed) ...[
        Row(
          children: [
            StopNumber(number: i + 1, size: 36),
            const SizedBox(width: GlimgaSpace.md),
            Expanded(child: Text(st.stop.name.resolve(language), style: GlimgaText.label)),
          ],
        ),
        const SizedBox(height: GlimgaSpace.sm),
      ],
    ];
  }
}

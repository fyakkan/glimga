import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/responsive.dart';
import '../../core/widgets/glimga_pressable.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/models/common.dart';
import '../../data/providers.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import '../settings/settings_controller.dart';
import '../suggestions/suggestions_controller.dart';
import 'glimmer_walk_page.dart';
import 'scenic_route_page.dart';
import 'scenic_routing.dart';
import 'walk_state.dart';

Future<void> openRoutePicker(BuildContext context) =>
    Navigator.of(context).push<void>(CupertinoPageRoute(builder: (_) => const RoutePickerPage()));

/// Walk mode A: go ANYWHERE. Tap the map (pin can be dragged) or pick a
/// place; we route the beautiful way at runtime. Ready-made routes stay
/// available (they also work offline).
class RoutePickerPage extends ConsumerStatefulWidget {
  const RoutePickerPage({super.key});

  @override
  ConsumerState<RoutePickerPage> createState() => _RoutePickerPageState();
}

class _RoutePickerPageState extends ConsumerState<RoutePickerPage> {
  final MapController _map = MapController();
  LatLng? _dest;
  LatLng? _manualStart;
  bool _settingStart = false;
  String _query = '';

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _onMapTap(LatLng p) {
    final s = AppStrings.of(context);
    if (!MunichBounds.contains(p.latitude, p.longitude)) {
      showGlimgaToast(context, s.pickInMunich, icon: GlimgaIcons.info);
      return;
    }
    setState(() {
      if (_settingStart) {
        _manualStart = p;
        _settingStart = false;
      } else {
        _dest = p;
      }
    });
  }

  void _dragPin(DragUpdateDetails d) {
    final pin = _dest;
    if (pin == null) return;
    try {
      final camera = _map.camera;
      final next = camera.screenOffsetToLatLng(camera.latLngToScreenOffset(pin) + d.delta);
      if (MunichBounds.contains(next.latitude, next.longitude)) setState(() => _dest = next);
    } on Object catch (_) {
      // Map not ready yet.
    }
  }

  void _go(LatLng? start, LatLng end, String name) {
    if (start == null) {
      setState(() => _settingStart = true);
      showGlimgaToast(context, AppStrings.of(context).tapForStart, icon: GlimgaIcons.location);
      return;
    }
    unawaited(openScenicRoute(context, RouteRequest(start: start, end: end, endName: name)));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final language = ref.watch(settingsProvider.select((st) => st.language));
    final locationAsync = ref.watch(userLocationProvider);
    final location = locationAsync.value;
    final start = location?.point ?? _manualStart;
    final routes = ref.watch(routesProvider);
    final scenic = ref.watch(scenicDataProvider).value ?? const ScenicData();
    final places = ref.watch(contentProvider).value?.places ?? const [];

    // Popular spots first, then our places (each id once).
    final popularIds = {for (final d in scenic.popular) d.id};
    final destinations = <Destination>[
      ...scenic.popular,
      for (final p in places)
        if (!popularIds.contains(p.id) &&
            p.lat != null &&
            p.lon != null &&
            MunichBounds.contains(p.lat ?? 0, p.lon ?? 0))
          Destination(id: p.id, name: p.name, point: LatLng(p.lat ?? 0, p.lon ?? 0)),
    ];
    final q = _query.trim().toLowerCase();
    final shown = [
      for (final d in destinations)
        if (q.isEmpty || d.name.resolve(language).toLowerCase().contains(q)) d,
    ];

    // Location status line.
    final Widget status = switch (locationAsync) {
      AsyncData(value: final UserLocation l) when l.demo => MetaRow(icon: GlimgaIcons.demo, text: s.demoLocationOn),
      AsyncData(value: final UserLocation l) when l.point != null =>
        MetaRow(icon: GlimgaIcons.location, text: s.locationWhy),
      AsyncData() => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InfoTip(icon: GlimgaIcons.location, text: _settingStart ? s.tapForStart : s.noLocation),
            const SizedBox(height: GlimgaSpace.sm),
            Wrap(
              spacing: GlimgaSpace.sm,
              runSpacing: GlimgaSpace.sm,
              children: [
                GlimgaChip(
                  label: s.setStart,
                  icon: GlimgaIcons.location,
                  selected: _settingStart,
                  onTap: () => setState(() => _settingStart = !_settingStart),
                ),
                GlimgaChip(
                  label: s.useDemoLocation,
                  icon: GlimgaIcons.demo,
                  selected: false,
                  onTap: () => ref.read(demoProvider.notifier).setLocation(LocationPreset.marienplatz),
                ),
              ],
            ),
          ],
        ),
      _ => MetaRow(icon: GlimgaIcons.location, text: s.locating),
    };

    final dest = _dest;
    final map = SizedBox(
      height: 300,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(GlimgaRadius.md),
        child: Stack(
          children: [
            const Positioned.fill(child: Skeleton(child: SkeletonBox(height: double.infinity, radius: 0))),
            FlutterMap(
              key: const Key('dest-map'),
              mapController: _map,
              options: MapOptions(
                initialCenter: start ?? munichCentre,
                initialZoom: 14,
                backgroundColor: const Color(0x00000000),
                onTap: (_, p) => _onMapTap(p),
                interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'de.glimga.glimga',
                  maxNativeZoom: 19,
                  tileProvider: ref.watch(walkTileProviderProvider),
                ),
                MarkerLayer(
                  markers: [
                    if (start != null)
                      Marker(
                        point: start,
                        width: 28,
                        height: 28,
                        child: Semantics(
                          label: s.yourStart,
                          child: Container(
                            decoration: BoxDecoration(
                              color: GlimgaColors.teal,
                              shape: BoxShape.circle,
                              border: Border.all(color: GlimgaColors.surface, width: 3),
                            ),
                          ),
                        ),
                      ),
                    if (dest != null)
                      Marker(
                        point: dest,
                        width: 48,
                        height: 48,
                        alignment: Alignment.topCenter,
                        child: GestureDetector(
                          key: const Key('dest-pin'),
                          onPanUpdate: _dragPin,
                          child: Semantics(
                            label: s.yourPin,
                            child: const Icon(GlimgaIcons.destination, size: 40, color: GlimgaColors.ink),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            Positioned(right: 0, bottom: 0, child: OsmAttribution(text: s.osmAttribution)),
          ],
        ),
      ),
    );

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
                    maxWidth: 640,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(header: true, child: Text(s.routeQuestion, style: GlimgaText.headline)),
                        const SizedBox(height: GlimgaSpace.md),
                        Text(s.destHint, style: GlimgaText.bodyLarge),
                        const SizedBox(height: GlimgaSpace.md),
                        status,
                        const SizedBox(height: GlimgaSpace.md),
                        map,
                        if (dest != null) ...[
                          const SizedBox(height: GlimgaSpace.md),
                          GlimgaButton(
                            key: const Key('dest-go'),
                            label: s.goHere,
                            icon: GlimgaIcons.route,
                            onPressed: () => _go(start, dest, s.yourPin),
                          ),
                        ],
                        const SizedBox(height: GlimgaSpace.xl),
                        SectionTitle(s.readyRoutes, style: GlimgaText.navTitle),
                        ..._readyRoutes(routes, language, s),
                        const SizedBox(height: GlimgaSpace.lg),
                        SectionTitle(s.pickPlace, style: GlimgaText.navTitle),
                        TextField(
                          key: const Key('dest-filter'),
                          onChanged: (v) => setState(() => _query = v),
                          style: GlimgaText.body,
                          decoration: InputDecoration(
                            hintText: s.filterPlaces,
                            prefixIcon: const Icon(GlimgaIcons.filters),
                            filled: true,
                            fillColor: GlimgaColors.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(GlimgaRadius.md),
                              borderSide: const BorderSide(color: GlimgaColors.border),
                            ),
                          ),
                        ),
                        const SizedBox(height: GlimgaSpace.md),
                        for (final d in shown) ...[
                          _PlaceRow(
                            key: Key('dest-${d.id}'),
                            name: d.name.resolve(language),
                            onTap: () => _go(start, d.point, d.name.resolve(language)),
                          ),
                          const SizedBox(height: GlimgaSpace.sm),
                        ],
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

  List<Widget> _readyRoutes(AsyncValue<List<ResolvedWalk>> routes, AppLanguage language, AppStrings s) {
    return switch (routes) {
      AsyncData(:final value) => [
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
      _ => const [Skeleton(key: Key('routes-loading'), child: SkeletonBox(height: 88, radius: GlimgaRadius.md))],
    };
  }
}

/// One place in the destination list (>= 56 dp, dims on press).
class _PlaceRow extends StatelessWidget {
  const _PlaceRow({super.key, required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlimgaPressable(
      onTap: onTap,
      semanticLabel: name,
      scale: false,
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: GlimgaSpace.lg, vertical: GlimgaSpace.sm),
          decoration: BoxDecoration(
            color: GlimgaColors.surface,
            borderRadius: BorderRadius.circular(GlimgaRadius.md),
            border: Border.all(color: GlimgaColors.border, width: GlimgaSize.cardBorder),
          ),
          child: Row(
            children: [
              const Icon(GlimgaIcons.location, color: GlimgaColors.teal),
              const SizedBox(width: GlimgaSpace.md),
              Expanded(child: Text(name, style: GlimgaText.label)),
              const Icon(GlimgaIcons.chevron, color: GlimgaColors.inkSoft),
            ],
          ),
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

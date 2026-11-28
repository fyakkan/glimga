import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/links.dart';
import '../../core/responsive.dart';
import '../../core/widgets/glimga_widgets.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/models/common.dart';
import '../../data/models/weather.dart';
import '../../data/providers.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import '../settings/settings_controller.dart';
import '../suggestions/suggestions_controller.dart';
import 'walk_state.dart';

/// Opens the "Surprise me" Glimmer Walk.
Future<void> openGlimmerWalk(BuildContext context) =>
    Navigator.of(context).push<void>(CupertinoPageRoute(builder: (_) => const GlimmerWalkPage()));

/// Opens one hand-curated route of walk mode A.
Future<void> openRoute(BuildContext context, ResolvedWalk route) =>
    Navigator.of(context).push<void>(CupertinoPageRoute(builder: (_) => GlimmerWalkPage(route: route)));

/// "Surprise me" (no [route]): the walk of the day. With a [route]: walk
/// mode A, a nicer way to the chosen destination. Either way: numbered
/// stops on an OSM map, straight lines between them and a stop list with
/// "Open in Maps". The stop list works even when the map tiles cannot load.
class GlimmerWalkPage extends ConsumerWidget {
  const GlimmerWalkPage({super.key, this.route});

  final ResolvedWalk? route;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final fixed = route;
    final AsyncValue<ResolvedWalk?> walk = fixed != null ? AsyncData(fixed) : ref.watch(walkOfTheDayProvider);

    final Widget body = switch (walk) {
      AsyncData(value: final ResolvedWalk w) => _WalkContent(walk: w, isRoute: fixed != null),
      AsyncData() => MessageView(icon: GlimgaIcons.walk, title: s.walkNone, body: s.walkNoneBody),
      AsyncError() => MessageView(
          icon: GlimgaIcons.error,
          title: s.errorTitle,
          body: s.errorBody,
          actionLabel: s.retry,
          onAction: () => ref.invalidate(contentProvider),
        ),
      _ => const _WalkSkeleton(),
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
                  Expanded(
                    child: Text(fixed != null ? s.walkGoSomewhere : s.walkSurpriseMe, style: GlimgaText.navTitle),
                  ),
                ],
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _WalkContent extends ConsumerWidget {
  const _WalkContent({required this.walk, this.isRoute = false});

  final ResolvedWalk walk;

  /// Mode A: the user picked the destination, so no "shortest because it
  /// rains" tip, and the title reads "To Marienplatz".
  final bool isRoute;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final language = ref.watch(settingsProvider.select((st) => st.language));
    final wet = !isRoute && !(ref.watch(effectiveWeatherProvider)?.condition.isDry ?? true);
    final w = walk.walk;
    final intro = w.intro.resolve(language);

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            isRoute ? s.routeTo(w.title.resolve(language)) : w.title.resolve(language),
            style: GlimgaText.headline,
          ),
        ),
        const SizedBox(height: GlimgaSpace.sm),
        MetaRow(icon: GlimgaIcons.duration, text: s.walkDuration(w.durationMinutes, w.area)),
        if (intro.isNotEmpty) ...[
          const SizedBox(height: GlimgaSpace.md),
          Text(intro, style: GlimgaText.bodyLarge),
        ],
        if (wet) ...[
          const SizedBox(height: GlimgaSpace.md),
          InfoTip(text: s.walkRainy, icon: GlimgaIcons.weather(WeatherCondition.rain)),
        ],
      ],
    );

    final stopList = _StopList(walk: walk, language: language);
    final note = MetaRow(icon: GlimgaIcons.info, text: s.walkStraightLines);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= Breakpoints.medium && constraints.maxWidth > constraints.maxHeight;
        if (wide) {
          // Tablet landscape: map fills the left side, list scrolls on the right.
          return Padding(
            padding: EdgeInsets.fromLTRB(context.gutter, GlimgaSpace.sm, context.gutter, GlimgaSpace.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: WalkMap(walk: walk)),
                      const SizedBox(height: GlimgaSpace.sm),
                      note,
                    ],
                  ),
                ),
                SizedBox(width: context.gutter * 1.5),
                Expanded(
                  flex: 5,
                  child: ListView(
                    children: [header, const SizedBox(height: GlimgaSpace.xl), stopList],
                  ),
                ),
              ],
            ),
          );
        }
        final mapHeight = (constraints.maxHeight * 0.42).clamp(220.0, 420.0);
        return ListView(
          padding: const EdgeInsets.only(top: GlimgaSpace.sm, bottom: GlimgaSpace.xxxl),
          children: [
            ResponsiveCenter(
              maxWidth: 640,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  const SizedBox(height: GlimgaSpace.xl),
                  SizedBox(height: mapHeight, child: WalkMap(walk: walk)),
                  const SizedBox(height: GlimgaSpace.sm),
                  note,
                  const SizedBox(height: GlimgaSpace.xl),
                  stopList,
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StopList extends StatelessWidget {
  const _StopList({required this.walk, required this.language});

  final ResolvedWalk walk;
  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < walk.stops.length; i++) ...[
          if (i > 0) const SizedBox(height: GlimgaSpace.md),
          _StopTile(number: i + 1, stop: walk.stops[i], language: language, strings: s),
        ],
      ],
    );
  }
}

class _StopTile extends StatelessWidget {
  const _StopTile({required this.number, required this.stop, required this.language, required this.strings});

  final int number;
  final ResolvedStop stop;
  final AppLanguage language;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final s = strings;
    final name = stop.stop.name.resolve(language);
    final note = stop.stop.note.resolve(language);
    final minutes = stop.walkMinutesFromPrevious;
    return GlimgaCard(
      key: Key('walk-stop-$number'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(label: s.walkStop(number), child: StopNumber(number: number)),
              const SizedBox(width: GlimgaSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: GlimgaText.cardTitle),
                    if (note.isNotEmpty) ...[
                      const SizedBox(height: GlimgaSpace.xs),
                      Text(note, style: GlimgaText.body),
                    ],
                    const SizedBox(height: GlimgaSpace.sm),
                    MetaRow(
                      icon: minutes == 0 ? GlimgaIcons.mission : GlimgaIcons.walk,
                      text: minutes == 0 ? s.walkStartHere : s.walkMinutesFromLast(minutes),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: GlimgaSpace.md),
          GlimgaButton(
            label: s.walkOpenInMaps,
            icon: GlimgaIcons.directions,
            kind: GlimgaButtonKind.secondary,
            onPressed: () => unawaited(_open(context, name)),
          ),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context, String name) async {
    final failed = strings.walkMapsFailed;
    final ok = await openFirstAvailable(mapsUris(stop.point, name, platform: Theme.of(context).platform));
    if (!ok && context.mounted) showGlimgaToast(context, failed, icon: GlimgaIcons.info);
  }
}

/// Numbered stop marker (amber fill, navy number and ring).
class StopNumber extends StatelessWidget {
  const StopNumber({super.key, required this.number, this.size = 40});

  final int number;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: GlimgaColors.glimmer,
            shape: BoxShape.circle,
            border: Border.all(color: GlimgaColors.ink, width: GlimgaSize.controlBorder),
          ),
          child: Text(
            '$number',
            textScaler: TextScaler.noScaling,
            style: GlimgaText.label.copyWith(fontSize: size * 0.45, height: 1),
          ),
        ),
      );
}

/// OSM map with numbered markers and straight dashed lines. When tiles keep
/// failing (offline) the map area shows a calm message with "Try again".
class WalkMap extends ConsumerStatefulWidget {
  const WalkMap({super.key, required this.walk});

  final ResolvedWalk walk;

  /// Tile errors before we give up and show the offline message. A single
  /// flaky tile is not worth hiding the whole map for.
  static const errorThreshold = 3;

  @override
  ConsumerState<WalkMap> createState() => _WalkMapState();
}

class _WalkMapState extends ConsumerState<WalkMap> {
  int _errors = 0;
  int _attempt = 0;

  void _onTileError(Object error) {
    if (!mounted || _errors >= WalkMap.errorThreshold) return;
    // Called during layout/paint: defer the rebuild.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _errors++);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final points = [for (final st in widget.walk.stops) st.point];
    final failed = _errors >= WalkMap.errorThreshold;
    final tileProvider = ref.watch(walkTileProviderProvider);

    return ClipRRect(
      borderRadius: BorderRadius.circular(GlimgaRadius.md),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(color: GlimgaColors.border, width: GlimgaSize.cardBorder),
          borderRadius: BorderRadius.circular(GlimgaRadius.md),
        ),
        child: failed
            ? ColoredBox(
                key: const Key('walk-map-error'),
                color: GlimgaColors.sand,
                child: SingleChildScrollView(
                  child: MessageView(
                    icon: GlimgaIcons.offline,
                    title: s.errorTitle,
                    body: s.walkMapError,
                    actionLabel: s.retry,
                    onAction: () => setState(() {
                      _errors = 0;
                      _attempt++;
                    }),
                  ),
                ),
              )
            : Semantics(
                label: s.walkMapLabel,
                child: Stack(
                  children: [
                    // Skeleton under the tiles: visible until they arrive.
                    const Positioned.fill(child: Skeleton(child: SkeletonBox(height: double.infinity, radius: 0))),
                    FlutterMap(
                      key: ValueKey(_attempt),
                      options: MapOptions(
                        initialCameraFit: CameraFit.coordinates(
                          coordinates: points,
                          padding: const EdgeInsets.all(48),
                          maxZoom: 17,
                        ),
                        backgroundColor: const Color(0x00000000),
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.pinchZoom | InteractiveFlag.doubleTapZoom,
                        ),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'de.glimga.glimga',
                          maxNativeZoom: 19,
                          tileProvider: tileProvider,
                          errorTileCallback: (tile, error, stackTrace) => _onTileError(error),
                        ),
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: points,
                              color: GlimgaColors.ink,
                              strokeWidth: 4,
                              pattern: StrokePattern.dashed(segments: const [14, 10]),
                            ),
                          ],
                        ),
                        MarkerLayer(
                          markers: [
                            for (var i = 0; i < points.length; i++)
                              Marker(point: points[i], width: 40, height: 40, child: StopNumber(number: i + 1)),
                          ],
                        ),
                      ],
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: _OsmAttribution(text: s.osmAttribution),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// Always-visible OSM attribution (required by the OSM tile policy).
class _OsmAttribution extends StatelessWidget {
  const _OsmAttribution({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        key: const Key('osm-attribution'),
        color: GlimgaColors.surface.withValues(alpha: 0.9),
        padding: const EdgeInsets.symmetric(horizontal: GlimgaSpace.sm, vertical: GlimgaSpace.xs),
        child: Text(text, style: GlimgaText.meta.copyWith(color: GlimgaColors.ink)),
      );
}

class _WalkSkeleton extends StatelessWidget {
  const _WalkSkeleton();

  @override
  Widget build(BuildContext context) => ListView(
        padding: EdgeInsets.all(context.gutter),
        children: const [
          Skeleton(
            key: Key('walk-loading'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 220, height: 32),
                SizedBox(height: GlimgaSpace.lg),
                SkeletonLines(lines: 2),
                SizedBox(height: GlimgaSpace.xl),
                SkeletonBox(height: 260, radius: GlimgaRadius.md),
                SizedBox(height: GlimgaSpace.xl),
                SkeletonBox(height: 120, radius: GlimgaRadius.md),
              ],
            ),
          ),
        ],
      );
}

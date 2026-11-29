import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/links.dart';
import '../../core/responsive.dart';
import '../../core/widgets/glimga_confetti.dart';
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
import 'walk_progress.dart';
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

class _WalkContent extends ConsumerStatefulWidget {
  const _WalkContent({required this.walk, this.isRoute = false});

  final ResolvedWalk walk;

  /// Mode A: the user picked the destination, so no "shortest because it
  /// rains" tip, and the title reads "To Marienplatz".
  final bool isRoute;

  @override
  ConsumerState<_WalkContent> createState() => _WalkContentState();
}

class _WalkContentState extends ConsumerState<_WalkContent> {
  final _confetti = GlimgaConfettiController();

  ResolvedWalk get walk => widget.walk;
  bool get isRoute => widget.isRoute;

  /// Progress key: walks and routes are separate lists, keep them apart.
  String get _progressKey => '${isRoute ? 'route' : 'walk'}-${walk.walk.id}';

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    final finished = await ref.read(walkProgressProvider.notifier).advance(_progressKey, walk.stops.length);
    if (finished && mounted) {
      unawaited(HapticFeedback.mediumImpact());
      _confetti.burst(0.6);
    }
  }

  Future<void> _restart() => ref.read(walkProgressProvider.notifier).restart(_progressKey);

  Future<void> _startInGoogleMaps() async {
    final failed = AppStrings.of(context).walkMapsFailed;
    final ok = await openFirstAvailable([googleMapsWalkingRoute(
        [for (final st in walk.stops) st.point],
        names: [for (final st in walk.stops) st.stop.mapsName],
      )]);
    if (!ok && mounted) showGlimgaToast(context, failed, icon: GlimgaIcons.info);
  }

  @override
  Widget build(BuildContext context) {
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
        MetaRow(
          key: const Key('walk-meta'),
          icon: GlimgaIcons.walkType(w.type),
          text: [
            s.walkTypeLabel(w.type),
            if (w.distanceMeters > 0) s.walkLength(w.distanceMeters, w.durationMinutes)
            else s.walkDuration(w.durationMinutes, ''),
          ].join(' · '),
        ),
        if (intro.isNotEmpty) ...[
          const SizedBox(height: GlimgaSpace.md),
          Text(intro, style: GlimgaText.bodyLarge),
        ],
        if (isRoute && walk.stops.length > 1) ...[
          const SizedBox(height: GlimgaSpace.md),
          InfoTip(
            key: const Key('walk-via'),
            icon: GlimgaIcons.route,
            text: s.walkVia(
              [for (final st in walk.stops.take(walk.stops.length - 1)) st.stop.name.resolve(language)].join(', '),
            ),
          ),
        ],
        if (!isRoute) ...[
          const SizedBox(height: GlimgaSpace.md),
          Align(
            alignment: Alignment.centerLeft,
            child: GlimgaButton(
              key: const Key('walk-show-another'),
              label: s.walkShowAnother,
              icon: GlimgaIcons.replay,
              kind: GlimgaButtonKind.secondary,
              expand: false,
              onPressed: () => ref.read(walkShuffleProvider.notifier).next(),
            ),
          ),
        ],
        if (wet) ...[
          const SizedBox(height: GlimgaSpace.md),
          InfoTip(text: s.walkRainy, icon: GlimgaIcons.weather(WeatherCondition.rain)),
        ],
      ],
    );

    final stopList = _StopList(walk: walk, language: language);
    final n = walk.stops.length;
    final step = ref.watch(walkProgressProvider.select((p) => p.stepOf(_progressKey))).clamp(0, n);
    final int? active = step < n ? step : null;
    final startButton = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlimgaButton(
          key: const Key('walk-start-google-maps'),
          label: s.walkStartInGoogleMaps,
          icon: GlimgaIcons.route,
          onPressed: () => unawaited(_startInGoogleMaps()),
        ),
        const SizedBox(height: GlimgaSpace.xs),
        Text(
          s.walkStartInGoogleMapsSub,
          textAlign: TextAlign.center,
          style: GlimgaText.meta.copyWith(color: GlimgaColors.inkSoft),
        ),
      ],
    );
    final guide = _StepGuide(
      walk: walk,
      step: step,
      language: language,
      onNext: () => unawaited(_next()),
      onRestart: () => unawaited(_restart()),
    );
    // Keyed by walk: "Show another" builds a fresh map that fits the new route.
    final map = WalkMap(key: ValueKey('walk-map-${walk.walk.id}'), walk: walk, activeIndex: active);

    final content = LayoutBuilder(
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
                      Expanded(child: map),
                    ],
                  ),
                ),
                SizedBox(width: context.gutter * 1.5),
                Expanded(
                  flex: 5,
                  child: ListView(
                    children: [
                      header,
                      const SizedBox(height: GlimgaSpace.lg),
                      startButton,
                      const SizedBox(height: GlimgaSpace.xl),
                      guide,
                      const SizedBox(height: GlimgaSpace.xl),
                      stopList,
                    ],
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
                  const SizedBox(height: GlimgaSpace.lg),
                  startButton,
                  const SizedBox(height: GlimgaSpace.xl),
                  SizedBox(height: mapHeight, child: map),
                  const SizedBox(height: GlimgaSpace.xl),
                  guide,
                  const SizedBox(height: GlimgaSpace.xl),
                  stopList,
                ],
              ),
            ),
          ],
        );
      },
    );
    return Stack(
      children: [
        Positioned.fill(child: content),
        Positioned.fill(
          child: Align(alignment: Alignment.topCenter, child: GlimgaConfetti(controller: _confetti)),
        ),
      ],
    );
  }
}

/// In-app guide under the map: one stop at a time with "Directions to this
/// stop" and "I'm here", then a small "Walk complete" moment. Progress is
/// kept per day (walkProgressProvider), so leaving the tab keeps it.
class _StepGuide extends StatelessWidget {
  const _StepGuide({
    required this.walk,
    required this.step,
    required this.language,
    required this.onNext,
    required this.onRestart,
  });

  final ResolvedWalk walk;
  final int step;
  final AppLanguage language;
  final VoidCallback onNext;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final n = walk.stops.length;
    final title = Semantics(header: true, child: Text(s.walkGuideTitle, style: GlimgaText.navTitle));

    if (step >= n) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title,
          const SizedBox(height: GlimgaSpace.md),
          GlimgaCard(
            key: const Key('walk-guide-complete'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const IconTile(icon: GlimgaIcons.done, size: 48, background: GlimgaColors.glimmer),
                    const SizedBox(width: GlimgaSpace.md),
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(s.walkComplete, style: GlimgaText.cardTitle),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: GlimgaSpace.md),
                Text(s.walkCompleteBody, style: GlimgaText.body),
                const SizedBox(height: GlimgaSpace.lg),
                GlimgaButton(
                  key: const Key('walk-restart'),
                  label: s.walkRestart,
                  icon: GlimgaIcons.reset,
                  kind: GlimgaButtonKind.secondary,
                  onPressed: onRestart,
                ),
              ],
            ),
          ),
        ],
      );
    }

    final stop = walk.stops[step];
    final name = stop.stop.name.resolve(language);
    final note = stop.stop.note.resolve(language);
    final last = step == n - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        title,
        const SizedBox(height: GlimgaSpace.md),
        GlimgaCard(
          key: const Key('walk-guide'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StopNumber(number: step + 1, size: 48, active: true),
                  const SizedBox(width: GlimgaSpace.md),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.walkStepOf(step + 1, n),
                            key: const Key('walk-guide-step'),
                            style: GlimgaText.meta.copyWith(color: GlimgaColors.inkSoft),
                          ),
                          Text(name, key: const Key('walk-guide-name'), style: GlimgaText.cardTitle),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (note.isNotEmpty) ...[
                const SizedBox(height: GlimgaSpace.sm),
                Text(note, style: GlimgaText.body),
              ],
              const SizedBox(height: GlimgaSpace.lg),
              GlimgaButton(
                key: const Key('walk-guide-directions'),
                label: s.walkDirectionsToStop,
                icon: GlimgaIcons.directions,
                kind: GlimgaButtonKind.secondary,
                onPressed: () => unawaited(_directions(context, stop)),
              ),
              const SizedBox(height: GlimgaSpace.sm),
              GlimgaButton(
                key: const Key('walk-guide-next'),
                label: last ? s.walkImHereFinish : s.walkImHereNext,
                icon: last ? GlimgaIcons.done : GlimgaIcons.next,
                kind: GlimgaButtonKind.secondary,
                onPressed: onNext,
              ),
              if (step > 0) ...[
                const SizedBox(height: GlimgaSpace.sm),
                GlimgaButton(
                  key: const Key('walk-restart'),
                  label: s.walkRestart,
                  icon: GlimgaIcons.reset,
                  kind: GlimgaButtonKind.link,
                  onPressed: onRestart,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _directions(BuildContext context, ResolvedStop stop) async {
    final failed = AppStrings.of(context).walkMapsFailed;
    final ok = await openFirstAvailable([googleMapsWalkingTo(stop.point, name: stop.stop.mapsName)]);
    if (!ok && context.mounted) showGlimgaToast(context, failed, icon: GlimgaIcons.info);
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
          _StopTile(
            number: i + 1,
            stop: walk.stops[i],
            language: language,
            strings: s,
            last: i == walk.stops.length - 1,
          ),
        ],
      ],
    );
  }
}

class _StopTile extends StatelessWidget {
  const _StopTile({
    required this.number,
    required this.stop,
    required this.language,
    required this.strings,
    this.last = false,
  });

  /// The destination gets a flag.
  final bool last;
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
                      icon: minutes == 0
                          ? GlimgaIcons.location
                          : (last ? GlimgaIcons.destination : GlimgaIcons.walk),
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
/// [active]: the stop the user is walking to (navy fill, amber ring).
/// [done]: already visited (white fill).
class StopNumber extends StatelessWidget {
  const StopNumber({super.key, required this.number, this.size = 40, this.active = false, this.done = false});

  final int number;
  final double size;
  final bool active;
  final bool done;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active
                ? GlimgaColors.ink
                : done
                    ? GlimgaColors.surface
                    : GlimgaColors.glimmer,
            shape: BoxShape.circle,
            border: Border.all(
              color: active ? GlimgaColors.glimmer : GlimgaColors.ink,
              width: active ? GlimgaSize.controlBorder * 2 : GlimgaSize.controlBorder,
            ),
          ),
          child: Text(
            '$number',
            textScaler: TextScaler.noScaling,
            style: GlimgaText.label.copyWith(
              fontSize: size * 0.45,
              height: 1,
              color: active ? GlimgaColors.surface : GlimgaColors.ink,
            ),
          ),
        ),
      );
}

/// OSM map with the real walking path (bundled, also offline) and numbered
/// stops on top. When tiles keep
/// failing (offline) the map area shows a calm message with "Try again".
class WalkMap extends ConsumerStatefulWidget {
  const WalkMap({super.key, required this.walk, this.activeIndex});

  final ResolvedWalk walk;

  /// Stop the user is walking to (highlighted, map centred on it once the
  /// walk has started). Null: no stop highlighted (not started / finished).
  final int? activeIndex;

  /// Tile errors before we give up and show the offline message. A single
  /// flaky tile is not worth hiding the whole map for.
  static const errorThreshold = 3;

  @override
  ConsumerState<WalkMap> createState() => _WalkMapState();
}

class _WalkMapState extends ConsumerState<WalkMap> {
  int _errors = 0;
  int _attempt = 0;
  MapController _controller = MapController();
  bool _ready = false;

  /// Zoom when centring on one stop.
  static const _stopZoom = 16.0;

  List<LatLng> get _points => [for (final st in widget.walk.stops) st.point];

  /// The whole route (not only the stops) fits on open.
  CameraFit get _fitAll =>
      CameraFit.coordinates(coordinates: widget.walk.line, padding: const EdgeInsets.all(40), maxZoom: 17);

  void _focus() {
    if (!_ready) return;
    final active = widget.activeIndex;
    try {
      if (active != null && active > 0 && active < _points.length) {
        _controller.move(_points[active], _stopZoom);
      } else {
        _controller.fitCamera(_fitAll);
      }
    } on Object catch (_) {
      // The map can be mid-rebuild (e.g. retry); the next change refocuses.
    }
  }

  @override
  void didUpdateWidget(WalkMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeIndex != widget.activeIndex) _focus();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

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
    final points = _points;
    final active = widget.activeIndex;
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
                      _ready = false;
                      _controller.dispose();
                      _controller = MapController();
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
                      mapController: _controller,
                      options: MapOptions(
                        initialCameraFit: _fitAll,
                        onMapReady: () {
                          _ready = true;
                          // Coming back mid-walk: centre on the current stop.
                          if ((active ?? 0) > 0) _focus();
                        },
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
                            // Smooth, rounded route in teal with a soft white
                            // outline so it reads on any tile colour.
                            Polyline(
                              points: widget.walk.line,
                              color: GlimgaColors.teal,
                              strokeWidth: 5,
                              borderStrokeWidth: 2.5,
                              borderColor: GlimgaColors.surface.withValues(alpha: 0.9),
                              strokeCap: StrokeCap.round,
                              strokeJoin: StrokeJoin.round,
                            ),
                          ],
                        ),
                        MarkerLayer(
                          markers: [
                            for (var i = 0; i < points.length; i++)
                              if (i != active)
                                Marker(
                                  point: points[i],
                                  width: 40,
                                  height: 40,
                                  child: StopNumber(
                                    key: Key('walk-marker-${i + 1}'),
                                    number: i + 1,
                                    done: active != null ? i < active : false,
                                  ),
                                ),
                            // The current stop: bigger, on top.
                            if (active != null && active < points.length)
                              Marker(
                                point: points[active],
                                width: 52,
                                height: 52,
                                child: StopNumber(
                                  key: Key('walk-marker-active-${active + 1}'),
                                  number: active + 1,
                                  size: 52,
                                  active: true,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: OsmAttribution(text: s.osmAttribution),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// Always-visible OSM attribution (required by the OSM tile policy).
class OsmAttribution extends StatelessWidget {
  const OsmAttribution({super.key, required this.text});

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

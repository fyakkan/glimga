import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/glimga_widgets.dart';
import '../../l10n/app_strings.dart';
import '../../theme/glimga_icons.dart';
import '../../theme/glimga_theme.dart';
import '../shell/shell_scope.dart';
import 'smile_gate.dart';
import 'smile_service.dart';

enum _Phase { idle, starting, running, failed }

/// Smile-to-unlock: front camera + on-device detection with a live meter.
/// The Skip button is visible from the very first frame and in every state.
/// The camera is released when the tab is hidden, the app is backgrounded
/// or this widget is disposed; starting again always creates a new session.
class SmileUnlockPanel extends ConsumerStatefulWidget {
  const SmileUnlockPanel({super.key, required this.onUnlocked});

  /// Called once with 0..1 (peak smile; 0 when skipped).
  final void Function(double strength) onUnlocked;

  @override
  ConsumerState<SmileUnlockPanel> createState() => _SmileUnlockPanelState();
}

class _SmileUnlockPanelState extends ConsumerState<SmileUnlockPanel> with WidgetsBindingObserver {
  _Phase _phase = _Phase.idle;
  SmileStartResult? _failure;
  SmileService? _service;
  SmileGate? _gate;
  Timer? _ticker;
  bool _noFace = false;

  /// Increments on every start/stop so late callbacks of an old session
  /// are ignored.
  int _session = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!ShellTabScope.isActive(context, ShellTab.surprise)) _stop();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Only real backgrounding releases the camera. `inactive` also happens
    // while the system permission dialog is shown – stopping then would
    // throw away the permission result.
    final backgrounded = state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached;
    if (backgrounded && _phase != _Phase.idle && _phase != _Phase.failed) {
      _stop();
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stop();
    super.dispose();
  }

  /// Releases the camera. Never calls setState (safe in dispose).
  void _stop() {
    _session++;
    _ticker?.cancel();
    _ticker = null;
    final service = _service;
    _service = null;
    _gate = null;
    _noFace = false;
    if (service != null) unawaited(service.stop());
    if (_phase == _Phase.starting || _phase == _Phase.running) _phase = _Phase.idle;
  }

  Future<void> _start() async {
    _stop();
    final session = _session;
    final service = ref.read(smileServiceFactoryProvider)();
    _service = service;
    _gate = SmileGate(startedAt: clock.now());
    setState(() {
      _phase = _Phase.starting;
      _failure = null;
    });

    SmileStartResult result;
    try {
      result = await service.start((reading) => _onReading(session, reading));
    } on Object {
      result = SmileStartResult.error;
    }
    if (!mounted || session != _session) {
      unawaited(service.stop());
      return;
    }
    if (result != SmileStartResult.started) {
      _stop();
      setState(() {
        _phase = _Phase.failed;
        _failure = result;
      });
      return;
    }
    // Restart the no-face clock once the camera is actually running.
    _gate = SmileGate(startedAt: clock.now());
    setState(() => _phase = _Phase.running);
    _ticker = Timer.periodic(const Duration(milliseconds: 500), (_) {
      final gate = _gate;
      if (gate == null || !mounted) return;
      final noFace = gate.noFaceFor(clock.now());
      if (noFace != _noFace) setState(() => _noFace = noFace);
    });
  }

  void _onReading(int session, SmileReading reading) {
    if (!mounted || session != _session) return;
    final gate = _gate;
    if (gate == null) return;
    gate.feed(reading, clock.now());
    if (gate.unlocked) {
      final strength = gate.peak;
      _stop();
      setState(() {});
      widget.onUnlocked(strength);
      return;
    }
    setState(() => _noFace = gate.noFaceFor(clock.now()));
  }

  void _skip() {
    _stop();
    setState(() {});
    widget.onUnlocked(0);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final failed = _phase == _Phase.failed;

    final Widget body = switch (_phase) {
      _Phase.idle => GlimgaButton(label: s.startSmile, icon: GlimgaIcons.camera, onPressed: _start),
      _Phase.starting => SizedBox(
          height: GlimgaSize.button,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CupertinoActivityIndicator(color: GlimgaColors.ink),
              const SizedBox(width: GlimgaSpace.md),
              Text(s.smileStarting, style: GlimgaText.body),
            ],
          ),
        ),
      _Phase.running => _RunningView(
          preview: _service?.buildPreview() ?? const SizedBox.shrink(),
          level: _gate?.level ?? 0,
          status: _noFace
              ? s.smileNoFace
              : (_gate?.holding ?? false)
                  ? s.smileKeepGoing
                  : s.smileLookHere,
          meterLabel: s.smileMeter,
        ),
      _Phase.failed => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _FailureView(
              text: switch (_failure) {
                SmileStartResult.permissionDenied => s.smilePermissionDenied,
                SmileStartResult.noFrontCamera => s.smileNoCamera,
                _ => s.smileError,
              },
            ),
            // E.g. after allowing the camera in the system settings.
            Align(
              alignment: Alignment.centerLeft,
              child: GlimgaButton(
                label: s.retry,
                icon: GlimgaIcons.replay,
                kind: GlimgaButtonKind.link,
                expand: false,
                onPressed: _start,
              ),
            ),
          ],
        ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(GlimgaSpace.md),
          decoration: BoxDecoration(color: GlimgaColors.sand, borderRadius: BorderRadius.circular(GlimgaRadius.sm)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(GlimgaIcons.lock, size: 22, color: GlimgaColors.ink),
              const SizedBox(width: GlimgaSpace.md),
              Expanded(child: Text(s.privacyNote, style: GlimgaText.body)),
            ],
          ),
        ),
        const SizedBox(height: GlimgaSpace.lg),
        AnimatedSwitcher(duration: GlimgaMotion.standard, child: KeyedSubtree(key: ValueKey(_phase), child: body)),
        const SizedBox(height: GlimgaSpace.md),
        // Always visible, from the very first frame.
        GlimgaButton(
          label: s.skipSmile,
          kind: failed ? GlimgaButtonKind.primary : GlimgaButtonKind.secondary,
          pill: false,
          onPressed: _skip,
        ),
      ],
    );
  }
}

class _RunningView extends StatelessWidget {
  const _RunningView({required this.preview, required this.level, required this.status, required this.meterLabel});

  final Widget preview;
  final double level;
  final String status;
  final String meterLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(GlimgaSpace.xl),
            child: SizedBox(
              width: 240,
              height: 300,
              child: ColoredBox(
                color: GlimgaColors.sand,
                child: FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(width: 300, height: 400, child: preview),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: GlimgaSpace.lg),
        Semantics(
          label: meterLabel,
          value: '${(level * 100).round()} %',
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(meterLabel, style: GlimgaText.meta.copyWith(color: GlimgaColors.inkSoft)),
                const SizedBox(height: GlimgaSpace.xs),
                Container(
                  height: 20,
                  decoration: BoxDecoration(
                    color: GlimgaColors.sand,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: GlimgaColors.borderStrong),
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: AnimatedFractionallySizedBox(
                      duration: const Duration(milliseconds: 150),
                      widthFactor: level.clamp(0.0, 1.0),
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: GlimgaColors.ink, borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: GlimgaSpace.md),
        Semantics(liveRegion: true, child: Text(status, textAlign: TextAlign.center, style: GlimgaText.label)),
      ],
    );
  }
}

class _FailureView extends StatelessWidget {
  const _FailureView({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return GlimgaCard(
      child: Row(
        children: [
          const IconTile(icon: GlimgaIcons.noCamera, size: 48, background: GlimgaColors.sand),
          const SizedBox(width: GlimgaSpace.lg),
          Expanded(child: Semantics(liveRegion: true, child: Text(text, style: GlimgaText.body))),
        ],
      ),
    );
  }
}

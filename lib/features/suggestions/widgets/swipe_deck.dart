import 'dart:math' as math;

import 'package:flutter/widgets.dart';

enum SwipeDirection { left, right }

/// Lets buttons swipe the top card like a drag would.
class SwipeDeckController {
  _SwipeDeckState? _state;

  /// Swipes the top card away (ignored while a card is already flying).
  void swipe(SwipeDirection direction) => _state?._swipeOut(direction);
}

/// Builds the card at [index]; [progress] is -1 (left) .. 1 (right) and
/// reaches ±1 exactly where letting go would swipe the card away.
typedef SwipeCardBuilder = Widget Function(BuildContext context, int index, double progress);

/// A left/right swipe stack of cards with a visible deck behind.
///
/// Feel (tuned against normal iOS/Android card UIs):
/// - Horizontal-drag recogniser: the card only takes a gesture that moves
///   more sideways than up/down past the touch slop; steeper drags scroll
///   the page. Once it has the card, only the horizontal part is used
///   (axis lock), so the page never scrolls during a card drag.
/// - A card goes when dragged [thresholdFraction] of its width, or when
///   flung faster than [flingVelocity] in the drag direction; otherwise
///   it springs back.
class SwipeDeck extends StatefulWidget {
  const SwipeDeck({
    super.key,
    required this.count,
    required this.builder,
    required this.controller,
    this.onSwipe,
    this.onEnd,
    this.padding = EdgeInsets.zero,
    this.visibleCards = 3,
    this.backCardOffset = 18,
    this.backCardScale = 0.94,
    this.maxAngleDegrees = 12,
    this.thresholdFraction = 0.38,
    this.flingVelocity = 800,
  });

  final int count;
  final SwipeCardBuilder builder;
  final SwipeDeckController controller;

  /// Called after the card at `index` has left the screen.
  final void Function(int index, SwipeDirection direction)? onSwipe;

  /// Called once the last card is gone.
  final VoidCallback? onEnd;
  final EdgeInsets padding;
  final int visibleCards;
  final double backCardOffset;
  final double backCardScale;
  final double maxAngleDegrees;
  final double thresholdFraction;

  /// Logical pixels per second.
  final double flingVelocity;

  /// Minimum drag before a fling counts (no accidental flicks on a tap).
  static const double minFlingDistance = 32;

  @override
  State<SwipeDeck> createState() => _SwipeDeckState();
}

class _SwipeDeckState extends State<SwipeDeck> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this);
  Animation<double>? _tween;
  int _index = 0;
  double _dx = 0;
  double _cardWidth = 1;
  bool _flying = false;

  @override
  void initState() {
    super.initState();
    widget.controller._state = this;
    _anim.addListener(() {
      final tween = _tween;
      if (tween != null) setState(() => _dx = tween.value);
    });
  }

  @override
  void didUpdateWidget(SwipeDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller._state == this) oldWidget.controller._state = null;
      widget.controller._state = this;
    }
  }

  @override
  void dispose() {
    if (widget.controller._state == this) widget.controller._state = null;
    _anim.dispose();
    super.dispose();
  }

  bool get _reduceMotion => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  double get _threshold => math.max(1, _cardWidth * widget.thresholdFraction);

  Future<void> _animateTo(double target, Duration duration, Curve curve) async {
    _tween = Tween<double>(begin: _dx, end: target).animate(CurvedAnimation(parent: _anim, curve: curve));
    _anim.duration = _reduceMotion ? const Duration(milliseconds: 1) : duration;
    try {
      await _anim.forward(from: 0).orCancel;
    } on TickerCanceled {
      // Interrupted by a new drag: that drag owns the card now.
    }
  }

  Future<void> _swipeOut(SwipeDirection direction, {double velocity = 0}) async {
    if (_flying || _index >= widget.count) return;
    _flying = true;
    final sign = direction == SwipeDirection.right ? 1.0 : -1.0;
    final target = sign * (_cardWidth * 1.5);
    // Faster flings leave faster; a button press takes a calm 260 ms.
    final remaining = (target - _dx).abs();
    final ms = velocity.abs() > 0 ? (remaining / velocity.abs() * 1000).clamp(120.0, 260.0) : 260.0;
    await _animateTo(target, Duration(milliseconds: ms.round()), Curves.easeIn);
    if (!mounted) return;
    final gone = _index;
    _tween = null;
    setState(() {
      _index++;
      _dx = 0;
      _flying = false;
    });
    widget.onSwipe?.call(gone, direction);
    if (_index >= widget.count) widget.onEnd?.call();
  }

  void _springBack() {
    if (_dx == 0) return;
    // Slight overshoot, like iOS.
    _animateTo(0, const Duration(milliseconds: 320), Curves.easeOutBack).ignore();
  }

  void _onDragStart(DragStartDetails _) {
    if (_flying) return;
    _anim.stop();
    _tween = null;
  }

  void _onDragUpdate(DragUpdateDetails d) {
    if (_flying) return;
    setState(() => _dx += d.primaryDelta ?? d.delta.dx);
  }

  void _onDragEnd(DragEndDetails d) {
    if (_flying) return;
    final v = d.primaryVelocity ?? 0;
    final farEnough = _dx.abs() >= _threshold;
    final flung = v.abs() >= widget.flingVelocity && _dx.abs() >= SwipeDeck.minFlingDistance && v.sign == _dx.sign;
    if (farEnough || flung) {
      _swipeOut(_dx > 0 ? SwipeDirection.right : SwipeDirection.left, velocity: flung ? v : 0).ignore();
    } else {
      _springBack();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final padded = widget.padding.deflateSize(constraints.biggest);
        _cardWidth = padded.width.isFinite && padded.width > 0 ? padded.width : 1;
        final progress = (_dx / _threshold).clamp(-1.0, 1.0);
        // How far the next card has moved up into place (0 .. 1).
        final lift = progress.abs();

        Widget positioned(int index, Widget child) => Positioned(
          key: ValueKey('deck-card-$index'),
          left: widget.padding.left,
          top: widget.padding.top,
          width: padded.width,
          height: padded.height,
          child: child,
        );

        final children = <Widget>[];
        final last = math.min(widget.count - 1, _index + widget.visibleCards - 1);
        for (var i = last; i > _index; i--) {
          final depth = (i - _index) - lift;
          children.add(
            positioned(
              i,
              IgnorePointer(
                child: Transform.translate(
                  offset: Offset(0, widget.backCardOffset * depth),
                  child: Transform.scale(
                    // Scaled around the centre: only a slim edge peeks out.
                    scale: 1 - (1 - widget.backCardScale) * depth,
                    child: widget.builder(context, i, 0),
                  ),
                ),
              ),
            ),
          );
        }
        if (_index < widget.count) {
          final angle = (_dx / _cardWidth).clamp(-1.0, 1.0) * widget.maxAngleDegrees * math.pi / 180;
          children.add(
            positioned(
              _index,
              GestureDetector(
                onHorizontalDragStart: _onDragStart,
                onHorizontalDragUpdate: _onDragUpdate,
                onHorizontalDragEnd: _onDragEnd,
                onHorizontalDragCancel: _springBack,
                child: Transform.translate(
                  offset: Offset(_dx, 0),
                  child: Transform.rotate(
                    angle: angle,
                    // Rotate around a point below the card, like a hand
                    // holding its bottom edge.
                    origin: Offset(0, padded.height * 0.6),
                    child: widget.builder(context, _index, progress),
                  ),
                ),
              ),
            ),
          );
        }
        return Stack(clipBehavior: Clip.none, children: children);
      },
    );
  }
}

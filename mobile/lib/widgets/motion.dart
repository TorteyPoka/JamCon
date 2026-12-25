import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme/app_motion.dart';

/// Fades and slides [child] in when it first appears. Items of a list pass
/// their [index] to follow each other.
class Reveal extends StatefulWidget {
  const Reveal({super.key, this.index = 0, required this.child});

  final int index;
  final Widget child;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  // Later items are off screen, so they need not wait longer and longer.
  late final Duration _delay = AppMotion.stagger * min(widget.index, 8);
  late final _controller = AnimationController(
    vsync: this,
    duration: _delay + AppMotion.slow,
  );
  late final Animation<double> _shown = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      _delay.inMilliseconds / _controller.duration!.inMilliseconds,
      1,
      curve: AppMotion.curve,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.value = 1;
    } else if (_controller.isDismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _shown,
    child: AnimatedBuilder(
      animation: _shown,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, 24 * (1 - _shown.value)),
        child: child,
      ),
      child: widget.child,
    ),
  );
}

/// Grows [child] from nothing with a little bounce.
class PopIn extends StatelessWidget {
  const PopIn({
    super.key,
    required this.child,
    this.duration = AppMotion.slow,
    this.alignment = Alignment.center,
  });

  final Widget child;
  final Duration duration;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween(begin: 0.0, end: 1.0),
    duration: AppMotion.reduced(context) ? Duration.zero : duration,
    curve: AppMotion.bounce,
    builder: (_, scale, child) =>
        Transform.scale(scale: scale, alignment: alignment, child: child),
    child: child,
  );
}

/// Presses in what is under the finger. [builder] gets the callback for the
/// `onHighlightChanged` of its InkWell, so that a button inside of a card does
/// not press the card too.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.builder, this.scale = .97});

  final Widget Function(ValueChanged<bool> onHighlight) builder;
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: _pressed ? widget.scale : 1,
    duration: AppMotion.fast,
    curve: AppMotion.curve,
    child: widget.builder((pressed) {
      if (mounted) setState(() => _pressed = pressed);
    }),
  );
}

/// Runs over and over, unless the phone is set to show less motion.
class Looping extends StatefulWidget {
  const Looping({super.key, required this.duration, required this.builder});

  final Duration duration;

  /// The value goes from 0 to 1 and starts again.
  final Widget Function(BuildContext context, double value) builder;

  @override
  State<Looping> createState() => _LoopingState();
}

class _LoopingState extends State<Looping> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => widget.builder(context, _controller.value),
    ),
  );
}

/// Bars that move like a sound meter.
class SoundBars extends StatelessWidget {
  const SoundBars({super.key, this.color = Colors.white, this.height = 18});

  final Color color;
  final double height;

  static const _phases = [0.0, .35, .7, .15];

  @override
  Widget build(BuildContext context) => Looping(
    duration: const Duration(milliseconds: 1400),
    builder: (_, value) => SizedBox(
      height: height,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 2.5,
        children: [
          for (final phase in _phases)
            Container(
              width: 3,
              height: height * (.6 + .4 * sin((value + phase) * 2 * pi)).abs(),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    ),
  );
}

/// A dot with rings that spread from it.
class PulseDot extends StatelessWidget {
  const PulseDot({super.key, required this.color, this.size = 8});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Looping(
    duration: const Duration(milliseconds: 1600),
    builder: (_, value) => SizedBox.square(
      dimension: size * 2,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size * (1 + value),
            height: size * (1 + value),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: .45 * (1 - value)),
            ),
          ),
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
        ],
      ),
    ),
  );
}

/// Fades and lifts the tab that was just opened.
class TabTransition extends StatefulWidget {
  const TabTransition({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<TabTransition> createState() => _TabTransitionState();
}

class _TabTransitionState extends State<TabTransition>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: AppMotion.medium,
    value: 1,
  );
  late final _shown = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.curve,
  );
  double _from = 0;

  @override
  void didUpdateWidget(TabTransition old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index || AppMotion.reduced(context)) return;
    _from = widget.index > old.index ? 24 : -24;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _shown.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _shown,
    child: AnimatedBuilder(
      animation: _shown,
      builder: (_, child) => Transform.translate(
        offset: Offset(_from * (1 - _shown.value), 0),
        child: child,
      ),
      child: widget.child,
    ),
  );
}

/// Lets the photo of a card grow into the photo of the page it opens. The same
/// studio can be on several cards, so only the tapped one flies.
class StudioPhotoHero extends StatefulWidget {
  const StudioPhotoHero({super.key, required this.builder});

  /// Call [fly] when the card is tapped.
  final Widget Function(Widget Function(Widget photo) wrap, VoidCallback fly)
  builder;

  /// The card that was tapped last.
  static Object? tapped;

  @override
  State<StudioPhotoHero> createState() => _StudioPhotoHeroState();
}

class _StudioPhotoHeroState extends State<StudioPhotoHero> {
  final _tag = Object();

  @override
  Widget build(BuildContext context) => widget.builder(
    (photo) => Hero(tag: _tag, child: photo),
    () => StudioPhotoHero.tapped = _tag,
  );
}

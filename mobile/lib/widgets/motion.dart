import 'dart:math';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_motion.dart';
import '../app/theme/app_radius.dart';

/// Fades and slides [child] in when it first comes into view, also while
/// scrolling. Items of a list pass their [index] to follow each other.
class Reveal extends StatefulWidget {
  const Reveal({super.key, this.index = 0, required this.child});

  final int index;
  final Widget child;

  /// Lets the parts of [column] appear one after another.
  static Widget column(Column column) => Column(
    mainAxisAlignment: column.mainAxisAlignment,
    mainAxisSize: column.mainAxisSize,
    crossAxisAlignment: column.crossAxisAlignment,
    spacing: column.spacing,
    children: [
      for (final (i, part) in column.children.indexed)
        switch (part) {
          Reveal() || SizedBox(child: null) || Flexible() || Spacer() => part,
          _ => Reveal(index: i, child: part),
        },
    ],
  );

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  // A long list should not keep anyone waiting.
  late final Duration _delay = AppMotion.stagger * min(widget.index, 8);
  late final _controller = AnimationController(
    vsync: this,
    duration: _delay + AppMotion.slow,
  );
  late final _shown = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      _delay.inMilliseconds / _controller.duration!.inMilliseconds,
      1,
      curve: AppMotion.curve,
    ),
  );
  ScrollPosition? _scroll;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _stopWaiting();
      _controller.value = 1;
      return;
    }
    if (!_controller.isDismissed) return;
    final scroll = Scrollable.maybeOf(context, axis: Axis.vertical)?.position;
    if (scroll != _scroll) {
      _stopWaiting();
      _scroll = scroll?..addListener(_showInView);
    }
    // Where it is on the screen is known after the layout.
    WidgetsBinding.instance.addPostFrameCallback((_) => _showInView());
  }

  void _stopWaiting() {
    _scroll?.removeListener(_showInView);
    _scroll = null;
  }

  void _showInView() {
    if (!mounted || !_controller.isDismissed) return;
    final box = context.findRenderObject();
    final page = _scroll?.context.storageContext.findRenderObject();
    if (box is RenderBox && page is RenderBox && box.hasSize && page.hasSize) {
      final top = box.localToGlobal(Offset.zero, ancestor: page).dy;
      if (top > page.size.height) return;
    }
    _stopWaiting();
    _controller.forward();
  }

  @override
  void dispose() {
    _stopWaiting();
    _shown.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _shown,
    // Screen readers find what is further down without scrolling.
    alwaysIncludeSemantics: true,
    child: AnimatedBuilder(
      animation: _shown,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, AppMotion.slide * (1 - _shown.value)),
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

/// How something answers to a mouse.
enum Hover {
  /// Buttons follow it a little.
  magnet,

  /// Cards rise.
  lift,
}

/// Presses in what is under the finger, and moves with a mouse. [builder] gets
/// the callback for the `onHighlightChanged` of its InkWell, so that a button
/// inside of a card does not press the card too.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.builder,
    this.scale = .95,
    this.hover = Hover.magnet,
    this.radius = AppRadius.md,
  });

  final Widget Function(ValueChanged<bool> onHighlight) builder;
  final double scale;
  final Hover hover;

  /// The corners of the shadow of a risen card.
  final double radius;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;
  bool _hovered = false;
  Offset _move = Offset.zero;

  void _follow(PointerEvent event) {
    final size = context.size;
    if (event.kind != PointerDeviceKind.mouse || size == null) return;
    if (widget.hover == Hover.lift) {
      if (_hovered) return;
      setState(() {
        _hovered = true;
        _move = const Offset(0, -AppMotion.lift);
      });
      return;
    }
    final from = event.localPosition - size.center(Offset.zero);
    setState(
      () => _move = Offset(
        (from.dx / size.width * 2).clamp(-1, 1) * AppMotion.magnet,
        (from.dy / size.height * 2).clamp(-1, 1) * AppMotion.magnet,
      ),
    );
  }

  void _leave(PointerEvent event) => setState(() {
    _hovered = false;
    _move = Offset.zero;
  });

  @override
  Widget build(BuildContext context) {
    final still = AppMotion.reduced(context);
    final shadow = AppColors.primary.withValues(alpha: _hovered ? .25 : 0);
    return MouseRegion(
      onHover: still ? null : _follow,
      onExit: _leave,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.fast),
        curve: AppMotion.curve,
        transform: Matrix4.translationValues(_move.dx, _move.dy, 0),
        decoration: widget.hover == Hover.lift
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(widget.radius),
                boxShadow: [
                  BoxShadow(
                    color: shadow,
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              )
            : null,
        child: AnimatedScale(
          scale: _pressed && !still ? widget.scale : 1,
          duration: AppMotion.of(context, AppMotion.fast),
          curve: AppMotion.curve,
          child: widget.builder((pressed) {
            if (mounted) setState(() => _pressed = pressed);
          }),
        ),
      ),
    );
  }
}

/// Turns one icon into the next when [state] changes.
class MorphIcon extends StatelessWidget {
  const MorphIcon({super.key, required this.state, required this.child});

  final Object state;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.of(context, AppMotion.medium),
    switchInCurve: AppMotion.bounce,
    switchOutCurve: Curves.easeIn,
    transitionBuilder: (child, animation) => ScaleTransition(
      scale: animation,
      child: RotationTransition(
        turns: Tween(begin: -.2, end: 0.0).animate(animation),
        child: child,
      ),
    ),
    child: KeyedSubtree(key: ValueKey(state), child: child),
  );
}

/// An outline whose colours travel around [child].
class AnimatedBorder extends StatefulWidget {
  const AnimatedBorder({
    super.key,
    required this.radius,
    this.width = 1.5,
    required this.child,
  });

  final double radius;
  final double width;
  final Widget child;

  @override
  State<AnimatedBorder> createState() => _AnimatedBorderState();
}

class _AnimatedBorderState extends State<AnimatedBorder>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AppMotion.reduced(context) ? _controller.stop() : _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      Positioned.fill(
        child: IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _BorderPainter(_controller, widget.radius, widget.width),
            ),
          ),
        ),
      ),
    ],
  );
}

class _BorderPainter extends CustomPainter {
  _BorderPainter(this.turn, this.radius, this.width) : super(repaint: turn);

  final Animation<double> turn;
  final double radius;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        box.deflate(width / 2),
        Radius.circular(radius - width / 2),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = SweepGradient(
          colors: const [
            AppColors.primary,
            AppColors.brandPink,
            AppColors.primaryBright,
            AppColors.primary,
          ],
          transform: GradientRotation(turn.value * 2 * pi),
        ).createShader(box),
    );
  }

  @override
  bool shouldRepaint(_BorderPainter old) =>
      old.radius != radius || old.width != width;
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

/// Fades in the tab that was just opened while it rises into place.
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

  @override
  void didUpdateWidget(TabTransition old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index && !AppMotion.reduced(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _controller,
    child: AnimatedBuilder(
      animation: _controller,
      builder: (_, child) => Transform.translate(
        offset: Offset(
          0,
          AppMotion.slide * (1 - AppMotion.curve.transform(_controller.value)),
        ),
        child: child,
      ),
      child: widget.child,
    ),
  );
}

/// Lets the photo of a card grow into the photo of the page it opens. The same
/// studio can be on several cards, so only the tapped one flies.
class StudioPhotoHero extends StatefulWidget {
  const StudioPhotoHero({
    super.key,
    required this.photo,
    required this.builder,
  });

  /// Stands in on the next page until the larger photo has loaded.
  final String photo;

  /// Call [fly] when the card is tapped.
  final Widget Function(Widget Function(Widget photo) wrap, VoidCallback fly)
  builder;

  /// The card that was tapped last.
  static ({Object tag, String photo})? tapped;

  @override
  State<StudioPhotoHero> createState() => _StudioPhotoHeroState();
}

class _StudioPhotoHeroState extends State<StudioPhotoHero> {
  final _tag = Object();

  @override
  Widget build(BuildContext context) => widget.builder(
    (photo) => Hero(tag: _tag, child: photo),
    () => StudioPhotoHero.tapped = (tag: _tag, photo: widget.photo),
  );
}

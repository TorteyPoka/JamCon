import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_motion.dart';

/// The quiet background of the main pages: a shifting gradient, two soft
/// glows and a grid that moves past. It fades out towards the bottom.
class AmbientBackdrop extends StatefulWidget {
  const AmbientBackdrop({super.key, required this.child, this.height});

  final Widget child;

  /// How far down it reaches. All the way by default.
  final double? height;

  @override
  State<AmbientBackdrop> createState() => _AmbientBackdropState();
}

class _AmbientBackdropState extends State<AmbientBackdrop>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: AppMotion.ambient,
  )..addListener(_step);

  /// Moves 30 times a second. More would not show and costs battery.
  final _time = ValueNotifier(0.0);

  void _step() {
    final steps = AppMotion.ambient.inSeconds * 30;
    _time.value = (_controller.value * steps).floor() / steps;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AppMotion.reduced(context) ? _controller.stop() : _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        bottom: widget.height == null ? 0 : null,
        height: widget.height,
        child: IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(painter: _BackdropPainter(_time)),
          ),
        ),
      ),
      widget.child,
    ],
  );
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.time) : super(repaint: time);

  final ValueNotifier<double> time;

  static const _cell = 36.0;

  /// Whole cells in one round, so that the start follows on from the end.
  static const _cellsPerRound = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final turn = time.value * 2 * pi;
    final strength = AppColors.isDark ? 1.0 : .6;
    canvas.clipRect(box);

    canvas.drawRect(
      box,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(cos(turn) * .8, -1),
          end: Alignment(-cos(turn) * .4, 1),
          colors: [
            Color.lerp(
              AppColors.primary,
              AppColors.brandPink,
              (1 + sin(turn)) / 4,
            )!.withValues(alpha: .20 * strength),
            AppColors.background.withValues(alpha: 0),
          ],
          stops: const [0, .8],
        ).createShader(box),
    );

    void glow(Offset center, double radius, Color color, double alpha) {
      final circle = Rect.fromCircle(center: center, radius: radius);
      canvas.drawRect(
        circle,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: alpha * strength),
              color.withValues(alpha: 0),
            ],
          ).createShader(circle),
      );
    }

    final reach = min(size.width, 520.0);
    glow(
      Offset(
        size.width * (.15 + .06 * sin(turn)),
        size.height * (.2 + .05 * cos(turn)),
      ),
      reach * .55,
      AppColors.primary,
      .28,
    );
    glow(
      Offset(
        size.width * (.9 + .05 * cos(turn)),
        size.height * (.35 + .06 * sin(turn)),
      ),
      reach * .45,
      AppColors.brandPink,
      .14,
    );

    final moved = time.value * _cell * _cellsPerRound % _cell;
    final line = Paint()
      ..strokeWidth = 1
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.text.withValues(alpha: .055),
          AppColors.text.withValues(alpha: 0),
        ],
        stops: const [0, .85],
      ).createShader(box);
    for (var x = moved; x < size.width; x += _cell) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (var y = moved; y < size.height; y += _cell) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }

    // Melts into the page, so that a glow near the lower edge is never cut.
    canvas.drawRect(
      box,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.background.withValues(alpha: 0),
            AppColors.background,
          ],
          stops: const [.45, 1],
        ).createShader(box),
    );
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.time != time;
}

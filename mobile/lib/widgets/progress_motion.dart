import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_motion.dart';
import '../app/theme/app_radius.dart';
import 'motion.dart';

/// Takes the place of something that is still loading.
class Skeleton extends StatelessWidget {
  const Skeleton({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.radius = AppRadius.sm,
  });

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    child: Looping(
      duration: const Duration(milliseconds: 1500),
      builder: (_, value) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            // The light passes from the left edge to the right one.
            begin: Alignment(-3 + 4 * value, 0),
            end: Alignment(-1 + 4 * value, 0),
            colors: [
              AppColors.surface,
              Color.lerp(AppColors.surface, AppColors.border, .8)!,
              AppColors.surface,
            ],
          ),
        ),
      ),
    ),
  );
}

/// An arc that grows and shrinks as it turns.
class JamSpinner extends StatelessWidget {
  const JamSpinner({super.key, this.size = 18, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    child: Looping(
      duration: const Duration(milliseconds: 1300),
      builder: (_, value) => CustomPaint(
        size: Size.square(size),
        painter: _SpinnerPainter(value, color ?? AppColors.primary),
      ),
    ),
  );
}

class _SpinnerPainter extends CustomPainter {
  const _SpinnerPainter(this.value, this.color);

  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final width = max(2.0, size.width / 9);
    final box = (Offset.zero & size).deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      box,
      0,
      2 * pi,
      false,
      paint..color = color.withValues(alpha: .18),
    );
    final sweep = pi * (.9 + .55 * sin(value * 2 * pi));
    canvas.drawArc(
      box,
      value * 4 * pi - sweep / 2,
      sweep,
      false,
      paint..color = color,
    );
  }

  @override
  bool shouldRepaint(_SpinnerPainter old) =>
      old.value != value || old.color != color;
}

/// A ring that draws itself, and then a tick.
class SuccessMark extends StatelessWidget {
  const SuccessMark({super.key, this.size = 80});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Done',
    child: TweenAnimationBuilder(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: AppMotion.of(context, AppMotion.celebrate),
      builder: (_, value, _) => CustomPaint(
        size: Size.square(size),
        painter: _SuccessPainter(value, AppColors.success),
      ),
    ),
  );
}

class _SuccessPainter extends CustomPainter {
  const _SuccessPainter(this.value, this.color);

  final double value;
  final Color color;

  static double _part(double value, double from, double to) =>
      AppMotion.curve.transform(((value - from) / (to - from)).clamp(0, 1));

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final width = size.width * .0375;
    final radius = (size.width - width) / 2;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;

    final ring = _part(value, 0, .65);
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = color.withValues(alpha: .13 * ring),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi * ring,
      false,
      stroke,
    );

    final tick = _part(value, .5, 1);
    if (tick > 0) {
      final path = Path()
        ..moveTo(size.width * .33, size.height * .51)
        ..lineTo(size.width * .45, size.height * .63)
        ..lineTo(size.width * .68, size.height * .39);
      final metric = path.computeMetrics().first;
      canvas.drawPath(
        metric.extractPath(0, metric.length * tick),
        stroke..strokeWidth = width * 1.3,
      );
    }
  }

  @override
  bool shouldRepaint(_SuccessPainter old) =>
      old.value != value || old.color != color;
}

import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_radius.dart';
import 'motion.dart';

/// The rounded, outlined container behind almost everything in the design.
/// The outline is drawn inside the box and takes no layout space, as in Figma.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.color,
    this.border,
    this.outlined = true,
    this.borderWidth = 1,
    this.radius = AppRadius.md,
    this.borderRadius,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.gradient,
  });

  final Widget child;

  /// Defaults to the surface.
  final Color? color;

  /// The colour of the outline, if there is one.
  final Color? border;
  final bool outlined;
  final double borderWidth;
  final double radius;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// Painted over [color].
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    Widget content = Padding(padding: padding, child: child);
    final corners = borderRadius ?? BorderRadius.circular(radius);
    if (gradient != null) {
      content = Ink(
        decoration: BoxDecoration(gradient: gradient),
        child: content,
      );
    }
    final shape = RoundedRectangleBorder(borderRadius: corners);
    Widget card(Widget inside) => Material(
      color: color ?? AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: shape.copyWith(
        side: outlined
            ? BorderSide(color: border ?? AppColors.border, width: borderWidth)
            : BorderSide.none,
      ),
      child: inside,
    );
    if (onTap == null) return card(content);
    return PressScale(
      hover: Hover.lift,
      radius: radius,
      scale: .985,
      builder: (onHighlight) => card(
        InkWell(
          onTap: onTap,
          onHighlightChanged: onHighlight,
          customBorder: shape,
          child: content,
        ),
      ),
    );
  }
}

/// A 1 px divider that takes no height, like Figma's line layers.
class CardLine extends StatelessWidget {
  const CardLine({super.key, this.dashed = false});

  final bool dashed;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(double.infinity, 0),
    painter: _LinePainter(dashed: dashed),
  );
}

class _LinePainter extends CustomPainter {
  const _LinePainter({required this.dashed});

  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.border;
    if (!dashed) {
      canvas.drawRect(Rect.fromLTWH(0, -1, size.width, 1), paint);
      return;
    }
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawRect(
        Rect.fromLTWH(x, -1, (size.width - x).clamp(0, 4), 1),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.dashed != dashed;
}

/// A dashed rounded outline around [child].
class DashedBorder extends StatelessWidget {
  const DashedBorder({
    super.key,
    required this.child,
    required this.radius,
    this.color,
  });

  final Widget child;
  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _DashedBorderPainter(
      radius: radius,
      color: color ?? AppColors.border,
    ),
    child: child,
  );
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.radius, required this.color});

  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(.5),
          Radius.circular(radius - .5),
        ),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..color = color;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 10) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.radius != radius || old.color != color;
}

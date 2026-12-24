import 'dart:ui';

import 'package:flutter/material.dart';

/// Centres [child] in a box with a blurred circle behind it.
class Glow extends StatelessWidget {
  const Glow({
    super.key,
    required this.size,
    required this.glowSize,
    required this.color,
    required this.blur,
    required this.child,
  });

  final double size;
  final double glowSize;
  final Color color;

  final double blur;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: (size - glowSize) / 2,
          top: (size - glowSize) / 2,
          width: glowSize,
          height: glowSize,
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: DecoratedBox(
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
        ),
        child,
      ],
    ),
  );
}

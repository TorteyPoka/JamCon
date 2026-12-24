import 'package:flutter/material.dart';

/// The ruled-paper photo behind JamNotes, cropped as in Figma. The position
/// and size are shares of the box width, so wide boxes show the same lines.
class NotebookBackground extends StatelessWidget {
  const NotebookBackground({
    super.key,
    required this.widthFactor,
    required this.leftFactor,
    required this.topFactor,
    required this.child,
  });

  final double widthFactor;
  final double leftFactor;
  final double topFactor;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      return ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: width * leftFactor,
              top: width * topFactor,
              width: width * widthFactor,
              height: width * widthFactor * 800 / 566,
              child: const Opacity(
                opacity: .8,
                child: Image(
                  image: AssetImage('assets/images/notebook.png'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            child,
          ],
        ),
      );
    },
  );
}

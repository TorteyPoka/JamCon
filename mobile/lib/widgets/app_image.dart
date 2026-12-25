import 'package:flutter/material.dart';

import '../app/theme/app_motion.dart';

/// Whether [path] is on the web rather than one of the app's assets.
bool isWebImage(String path) => path.startsWith('http');

ImageProvider imageFor(String path) =>
    isWebImage(path) ? NetworkImage(path) : AssetImage(path);

/// A photo from the app or from the web. Falls back to the studio placeholder
/// when it cannot be loaded.
class AppImage extends StatelessWidget {
  const AppImage(this.path, {super.key, this.width, this.height});

  final String path;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) => Image(
    image: imageFor(path),
    width: width,
    height: height,
    fit: BoxFit.cover,
    frameBuilder: (_, child, frame, ready) => ready
        ? child
        : AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: AppMotion.medium,
            child: child,
          ),
    errorBuilder: (_, _, _) => Image.asset(
      'assets/images/studio_cover.jpg',
      width: width,
      height: height,
      fit: BoxFit.cover,
    ),
  );
}

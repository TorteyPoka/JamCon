import 'package:flutter/material.dart';

import '../app/theme/app_motion.dart';
import 'progress_motion.dart';

/// Whether [path] is on the web rather than one of the app's assets.
bool isWebImage(String path) => path.startsWith('http');

ImageProvider imageFor(String path) =>
    isWebImage(path) ? NetworkImage(path) : AssetImage(path);

/// A photo from the app or from the web. Falls back to the studio placeholder
/// when it cannot be loaded.
class AppImage extends StatelessWidget {
  const AppImage(this.path, {super.key, this.width, this.height, this.preview});

  final String path;
  final double? width;
  final double? height;

  /// A photo that is loaded already, to show until this one is.
  final String? preview;

  @override
  Widget build(BuildContext context) => Image(
    image: imageFor(path),
    width: width,
    height: height,
    fit: BoxFit.cover,
    frameBuilder: (context, child, frame, ready) => ready
        ? child
        : Stack(
            fit: StackFit.passthrough,
            children: [
              if (preview case final preview?)
                Positioned.fill(
                  child: Image(image: imageFor(preview), fit: BoxFit.cover),
                )
              else if (frame == null && isWebImage(path))
                Positioned.fill(
                  child: Skeleton(
                    width: width ?? double.infinity,
                    height: height ?? double.infinity,
                    radius: 0,
                  ),
                ),
              AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: AppMotion.of(context, AppMotion.medium),
                child: child,
              ),
            ],
          ),
    errorBuilder: (_, _, _) => Image.asset(
      'assets/images/studio_cover.jpg',
      width: width,
      height: height,
      fit: BoxFit.cover,
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../app/theme/app_colors.dart';

/// An icon exported from Figma. The strokes stay 2 px at every size, so each
/// size is its own file: `assets/icons/<name>_<size>.svg`.
class AppIcon extends StatelessWidget {
  const AppIcon(this.name, {super.key, required this.size, this.color});

  final String name;
  final int size;

  /// Defaults to the colour for icons around it.
  final Color? color;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/icons/${name}_$size.svg',
    width: size.toDouble(),
    height: size.toDouble(),
    colorFilter: ColorFilter.mode(
      color ?? IconTheme.of(context).color ?? AppColors.text,
      BlendMode.srcIn,
    ),
  );
}

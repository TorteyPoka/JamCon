import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_motion.dart';

IconData _icon(bool full) =>
    full ? Icons.star_rounded : Icons.star_outline_rounded;

/// One to five stars.
class Stars extends StatelessWidget {
  const Stars(this.rating, {super.key, this.size = 14});

  final int rating;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$rating of 5 stars',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(_icon(i <= rating), size: size, color: AppColors.warning),
      ],
    ),
  );
}

/// Stars to tap.
class StarPicker extends StatelessWidget {
  const StarPicker({super.key, required this.rating, required this.onChanged});

  final int rating;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 1; i <= 5; i++)
        IconButton(
          tooltip: i == 1 ? '1 star' : '$i stars',
          iconSize: 36,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          style: const ButtonStyle(
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          color: AppColors.warning,
          icon: AnimatedScale(
            scale: i <= rating ? 1.12 : 1,
            duration: AppMotion.of(context, AppMotion.medium),
            curve: AppMotion.bounce,
            child: Icon(_icon(i <= rating)),
          ),
          onPressed: () => onChanged(i),
        ),
    ],
  );
}

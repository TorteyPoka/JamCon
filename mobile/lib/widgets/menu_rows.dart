import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_radius.dart';
import '../app/theme/app_typography.dart';
import 'app_icon.dart';
import 'surface_card.dart';

/// An icon with a line of text.
class IconLine extends StatelessWidget {
  const IconLine({
    super.key,
    required this.icon,
    required this.text,
    this.iconSize = 16,
    this.gap = 12,
    this.style,
  });

  final String icon;
  final String text;
  final int iconSize;
  final double gap;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      AppIcon(icon, size: iconSize, color: AppColors.primary),
      SizedBox(width: gap),
      Expanded(child: Text(text, style: style ?? AppTypography.geist(13))),
    ],
  );
}

/// A label on the left and a value on the right.
class ValueLine extends StatelessWidget {
  const ValueLine(
    this.label,
    this.value, {
    super.key,
    this.labelStyle,
    this.valueStyle,
  });

  final String label;
  final String value;
  final TextStyle? labelStyle;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style:
              labelStyle ??
              AppTypography.geist(13, color: AppColors.textSecondaryDark),
        ),
      ),
      const SizedBox(width: 8),
      Text(value, style: valueStyle ?? AppTypography.geist(13)),
    ],
  );
}

/// A row of the profile menu.
class MenuCard extends StatelessWidget {
  const MenuCard({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    radius: AppRadius.sm,
    padding: const EdgeInsets.all(14),
    onTap: onTap,
    child: Row(
      children: [
        AppIcon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: AppTypography.geist(14))),
        const AppIcon(
          'arrow_right',
          size: 14,
          color: AppColors.textSecondaryDark,
        ),
      ],
    ),
  );
}

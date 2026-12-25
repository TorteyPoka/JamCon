import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_radius.dart';
import '../app/theme/app_typography.dart';
import '../models/booking.dart';

/// A small tinted label such as CONFIRMED.
class StatusBadge extends StatelessWidget {
  const StatusBadge(
    this.label, {
    super.key,
    required this.color,
    this.fill,
    this.fontSize = 10,
    this.weight = FontWeight.w600,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    this.icon,
  });

  final String label;
  final Color color;

  /// Defaults to [color] at 13 %.
  final Color? fill;
  final double fontSize;
  final FontWeight weight;
  final EdgeInsets padding;
  final Widget? icon;

  /// The narrow badge of the schedule, shift and transaction rows.
  static const tight = EdgeInsets.symmetric(horizontal: 6, vertical: 2);

  static Color colorOf(BookingStatus status) => switch (status) {
    BookingStatus.pending => AppColors.warning,
    BookingStatus.confirmed || BookingStatus.completed => AppColors.success,
    BookingStatus.inProgress => AppColors.secondary,
    BookingStatus.rejected || BookingStatus.cancelled => AppColors.danger,
    BookingStatus.expired => AppColors.textMuted,
  };

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: fill ?? color.withAlpha(0x21),
      borderRadius: BorderRadius.circular(AppRadius.badge),
    ),
    child: Padding(
      padding: padding,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[icon!, const SizedBox(width: 4)],
          Text(
            label,
            style: AppTypography.geist(fontSize, weight: weight, color: color),
          ),
        ],
      ),
    ),
  );
}

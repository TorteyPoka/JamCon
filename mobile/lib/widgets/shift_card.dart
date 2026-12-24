import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_radius.dart';
import '../app/theme/app_typography.dart';
import '../models/studio_shift.dart';
import 'app_toggle.dart';
import 'status_badge.dart';
import 'surface_card.dart';

enum ShiftCardState { available, selected, unavailable, booked }

/// One shift in the artist's date picker and in the manager's shift editor.
class ShiftCard extends StatelessWidget {
  const ShiftCard({
    super.key,
    required this.shift,
    required this.state,
    this.selectedLabel = 'SELECTED',
    this.bookedBy,
    this.unavailableColor = AppColors.surfaceDark,
    this.onTap,
  });

  final StudioShift shift;
  final ShiftCardState state;
  final String selectedLabel;
  final String? bookedBy;
  final Color unavailableColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final selected = state == ShiftCardState.selected;
    final (label, color) = switch (state) {
      ShiftCardState.available => ('AVAILABLE', AppColors.success),
      ShiftCardState.selected => (selectedLabel, AppColors.primary),
      _ => ('UNAVAILABLE', AppColors.textSecondaryDark),
    };
    return Semantics(
      button: onTap != null,
      selected: selected,
      child: Opacity(
        opacity: state == ShiftCardState.unavailable ? .45 : 1,
        child: SurfaceCard(
          radius: AppRadius.sm,
          padding: const EdgeInsets.all(12),
          color: switch (state) {
            ShiftCardState.selected => AppColors.primaryTint,
            ShiftCardState.unavailable => unavailableColor,
            _ => AppColors.surfaceDark,
          },
          border: selected ? AppColors.primary : AppColors.border,
          onTap: onTap,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(shift.title, style: AppTypography.sora(13)),
                    Text(
                      shift.range,
                      style: AppTypography.geist(
                        11,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                    if (bookedBy != null)
                      Text(
                        'By: $bookedBy',
                        style: AppTypography.geist(
                          11,
                          weight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                  ],
                ),
              ),
              if (state == ShiftCardState.booked)
                StatusBadge(
                  'BOOKED',
                  color: AppColors.warning,
                  fill: AppColors.warning.withAlpha(0x1A),
                  padding: StatusBadge.tight,
                )
              else ...[
                Text(
                  label,
                  style: AppTypography.geist(
                    10,
                    weight: FontWeight.w600,
                    color: color,
                  ),
                ),
                const SizedBox(width: 8),
                SelectionDot(selected: selected),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

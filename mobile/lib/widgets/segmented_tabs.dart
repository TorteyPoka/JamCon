import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_radius.dart';
import '../app/theme/app_typography.dart';

/// The pill-shaped tab switcher.
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.height = 44,
    this.fontSize = 13,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.surfaceDark,
      borderRadius: BorderRadius.circular(AppRadius.sm),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, label) in labels.indexed)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == selected,
              child: Material(
                color: i == selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.xs),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                  onTap: () => onChanged(i),
                  child: Center(
                    child: Text(
                      label,
                      maxLines: 1,
                      style: AppTypography.sora(
                        fontSize,
                        weight: FontWeight.w600,
                        color: i == selected
                            ? Colors.white
                            : AppColors.textSecondaryDark,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

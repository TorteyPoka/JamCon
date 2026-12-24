import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_spacing.dart';
import '../app/theme/app_typography.dart';
import 'app_icon.dart';
import 'responsive.dart';

/// The four-tab bar of both flows. [items] pairs an icon name with a label.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  final List<(String icon, String label)> items;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    return ColoredBox(
      color: AppColors.backgroundDark,
      child: Padding(
        padding: EdgeInsets.only(bottom: inset),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surfaceDark,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: ContentWidth(
            maxWidth: AppBreakpoints.contentWidth,
            child: Row(
              children: [
                for (final (i, (icon, label)) in items.indexed)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == selected,
                      child: InkWell(
                        onTap: () => onSelected(i),
                        child: Padding(
                          padding: EdgeInsets.only(
                            top: 12,
                            // Room under the labels when there is no home bar.
                            bottom: max(4, 12 - inset),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppIcon(
                                icon,
                                size: 20,
                                color: i == selected
                                    ? AppColors.primary
                                    : AppColors.textSecondaryDark,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                label,
                                style: AppTypography.geist(
                                  10,
                                  weight: i == selected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: i == selected
                                      ? AppColors.primary
                                      : AppColors.textSecondaryDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

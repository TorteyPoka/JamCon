import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_motion.dart';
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
      color: AppColors.background,
      child: Padding(
        padding: EdgeInsets.only(bottom: inset),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: ContentWidth(
            maxWidth: AppBreakpoints.contentWidth,
            child: Stack(
              children: [
                // Slides to the open tab.
                Positioned.fill(
                  child: AnimatedAlign(
                    duration: AppMotion.of(context, AppMotion.medium),
                    curve: AppMotion.curve,
                    alignment: Alignment(
                      items.length < 2
                          ? 0
                          : -1 + 2 * selected / (items.length - 1),
                      -1,
                    ),
                    child: FractionallySizedBox(
                      widthFactor: 1 / items.length,
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Container(
                          width: 52,
                          height: 28,
                          margin: const EdgeInsets.only(top: 8),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: .22),
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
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
                                  AnimatedScale(
                                    scale: i == selected ? 1.1 : 1,
                                    duration: AppMotion.of(
                                      context,
                                      AppMotion.medium,
                                    ),
                                    curve: AppMotion.bounce,
                                    child: AppIcon(
                                      icon,
                                      size: 20,
                                      color: i == selected
                                          ? AppColors.text
                                          : AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    label,
                                    style: AppTypography.geist(
                                      10,
                                      weight: i == selected
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: i == selected
                                          ? AppColors.text
                                          : AppColors.textMuted,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

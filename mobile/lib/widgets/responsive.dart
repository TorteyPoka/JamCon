import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_spacing.dart';
import '../app/theme/app_typography.dart';
import 'app_button.dart';

/// Centres [child] and stops it from growing past [maxWidth].
class ContentWidth extends StatelessWidget {
  const ContentWidth({
    super.key,
    required this.child,
    this.maxWidth = AppBreakpoints.contentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}

/// The title row of a screen, with an optional back button and trailing action.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader(
    this.title, {
    super.key,
    this.onBack,
    this.trailing,
    this.fontSize = 18,
    this.outlinedBack = true,
  });

  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;
  final double fontSize;
  final bool outlinedBack;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(
      children: [
        if (onBack != null) ...[
          AppBackButton(
            onPressed: onBack!,
            border: outlinedBack ? AppColors.border : null,
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: AppTypography.sora(fontSize)),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// The action area pinned to the bottom of a screen.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({
    super.key,
    required this.child,
    this.raised = false,
    this.raisedInset = true,
  });

  final Widget child;

  /// Draws the bar on the lighter surface with a line above it.
  final bool raised;

  /// Whether the surface also covers the system's bottom inset.
  final bool raisedInset;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    final below = raised && raisedInset ? inset + 4 : inset;
    return ColoredBox(
      color: raised && raisedInset
          ? AppColors.surfaceDark
          : AppColors.backgroundDark,
      child: Padding(
        padding: EdgeInsets.only(bottom: below),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: raised ? AppColors.surfaceDark : null,
          ),
          child: Stack(
            children: [
              ContentWidth(child: child),
              if (raised)
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 1,
                  child: ColoredBox(color: AppColors.border),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

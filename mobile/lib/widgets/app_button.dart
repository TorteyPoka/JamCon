import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_motion.dart';
import '../app/theme/app_radius.dart';
import '../app/theme/app_typography.dart';
import 'progress_motion.dart';
import 'app_icon.dart';
import 'motion.dart';

enum AppButtonStyle {
  primary,
  accent,
  surface,
  outline,
  quiet,
  tinted,
  danger,
  dangerTinted,
  dangerText;

  Color get fill => switch (this) {
    primary => AppColors.primary,
    accent => AppColors.isDark ? AppColors.brandPink : AppColors.secondary,
    outline || quiet => Colors.transparent,
    tinted => AppColors.primaryTint,
    dangerTinted => AppColors.danger.withAlpha(0x21),
    surface || danger || dangerText => AppColors.surface,
  };

  Color? get border => switch (this) {
    primary || accent => null,
    tinted => AppColors.primary,
    danger || dangerTinted => AppColors.danger,
    surface || outline || quiet || dangerText => AppColors.border,
  };

  Color get text => switch (this) {
    primary || accent => Colors.white,
    surface || outline || tinted => AppColors.text,
    quiet => AppColors.textMuted,
    danger || dangerTinted || dangerText => AppColors.danger,
  };
}

/// Every text button in the design. Fills the width it is given.
class AppButton extends StatelessWidget {
  const AppButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.style = AppButtonStyle.primary,
    this.height = 48,
    this.fontSize = 14,
    this.icon,
    this.loading = false,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final AppButtonStyle style;
  final double height;
  final double fontSize;
  final Widget? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.sm);
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Opacity(
        opacity: onPressed == null ? .45 : 1,
        child: PressScale(
          builder: (onHighlight) => Material(
            color: style.fill,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: style.border == null
                  ? BorderSide.none
                  : BorderSide(color: style.border!),
            ),
            child: InkWell(
              borderRadius: radius,
              onTap: loading ? null : onPressed,
              onHighlightChanged: onHighlight,
              child: Ink(
                height: height,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: style == AppButtonStyle.primary
                      ? AppColors.primaryGradient
                      : null,
                ),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: AppMotion.of(context, AppMotion.medium),
                    child: loading
                        ? JamSpinner(color: style.text)
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (icon != null) ...[
                                IconTheme(
                                  data: IconThemeData(color: style.text),
                                  child: icon!,
                                ),
                                const SizedBox(width: 8),
                              ],
                              Flexible(
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.sora(
                                    fontSize,
                                    weight: FontWeight.w600,
                                    color: style.text,
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A round icon button.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.size = 36,
    this.color,
    this.border,
    this.radius,
  });

  final Widget icon;
  final VoidCallback onPressed;
  final String tooltip;
  final double size;

  /// Defaults to the surface. The icon is white on any other colour.
  final Color? color;
  final Color? border;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius ?? size / 2),
      side: border == null ? BorderSide.none : BorderSide(color: border!),
    );
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: PressScale(
          scale: .9,
          builder: (onHighlight) => Material(
            color: color ?? AppColors.surface,
            shape: shape,
            child: InkWell(
              customBorder: shape,
              onTap: onPressed,
              onHighlightChanged: onHighlight,
              child: SizedBox.square(
                dimension: size,
                child: Center(
                  child: IconTheme(
                    data: IconThemeData(
                      color: color == null ? AppColors.text : Colors.white,
                    ),
                    child: icon,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The back button of a screen header.
class AppBackButton extends StatelessWidget {
  const AppBackButton({
    super.key,
    required this.onPressed,
    this.color,
    this.outlined = true,
  });

  final VoidCallback onPressed;
  final Color? color;
  final bool outlined;

  @override
  Widget build(BuildContext context) => CircleIconButton(
    tooltip: 'Back',
    onPressed: onPressed,
    color: color,
    border: outlined ? AppColors.border : null,
    icon: const AppIcon('arrow_left', size: 16),
  );
}

/// A line of text that acts as a link.
class TextLink extends StatelessWidget {
  const TextLink(
    this.label, {
    super.key,
    required this.onPressed,
    required this.style,
  });

  final String label;
  final VoidCallback onPressed;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(AppRadius.badge),
      onTap: onPressed,
      child: Text(label, style: style),
    ),
  );
}

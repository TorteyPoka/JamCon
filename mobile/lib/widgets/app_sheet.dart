import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_radius.dart';
import '../app/theme/app_spacing.dart';
import '../app/theme/app_typography.dart';
import 'app_button.dart';
import 'app_toggle.dart';
import 'surface_card.dart';

/// Opens the design's bottom sheet: handle, title, line, then [builder].
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  String? subtitle,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  backgroundColor: Colors.transparent,
  barrierColor: AppColors.scrim,
  constraints: const BoxConstraints(maxWidth: AppBreakpoints.contentWidth),
  builder: (context) =>
      _AppSheet(title: title, subtitle: subtitle, child: builder(context)),
);

class _AppSheet extends StatelessWidget {
  const _AppSheet({required this.title, this.subtitle, required this.child});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final inset = media.viewPadding.bottom;
    final below = inset > 0 ? inset + 20 : 0.0;
    return Padding(
      padding: EdgeInsets.only(
        top: media.viewPadding.top + 24,
        bottom: media.viewInsets.bottom,
      ),
      child: Material(
        color: AppColors.surfaceDark,
        clipBehavior: Clip.antiAlias,
        shape: const _TopLineBorder(),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            20 + below,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 20,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Text(
                    title,
                    style: AppTypography.sora(18, weight: FontWeight.w800),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: AppTypography.geist(
                        13,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                ],
              ),
              const CardLine(),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Rounded top corners with a line along the top edge only.
class _TopLineBorder extends RoundedRectangleBorder {
  const _TopLineBorder()
    : super(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      );

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    const r = Radius.circular(AppRadius.xl - .5);
    final path = Path()
      ..moveTo(rect.left + .5, rect.top + AppRadius.xl)
      ..arcToPoint(Offset(rect.left + AppRadius.xl, rect.top + .5), radius: r)
      ..lineTo(rect.right - AppRadius.xl, rect.top + .5)
      ..arcToPoint(Offset(rect.right - .5, rect.top + AppRadius.xl), radius: r);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = AppColors.border,
    );
  }
}

/// The two buttons at the end of a sheet.
class SheetActions extends StatelessWidget {
  const SheetActions({
    super.key,
    required this.confirmLabel,
    required this.onConfirm,
    this.cancelLabel = 'Cancel',
    this.danger = false,
  });

  final String confirmLabel;
  final String cancelLabel;
  final VoidCallback onConfirm;
  final bool danger;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      Expanded(
        child: AppButton(
          cancelLabel,
          height: 42,
          style: AppButtonStyle.quiet,
          onPressed: () => Navigator.pop(context),
        ),
      ),
      Expanded(
        child: AppButton(
          confirmLabel,
          height: 42,
          style: danger ? AppButtonStyle.dangerTinted : AppButtonStyle.primary,
          onPressed: onConfirm,
        ),
      ),
    ],
  );
}

/// Asks to confirm. Resolves to true only when confirmed.
Future<bool> confirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool danger = false,
}) async =>
    await showAppSheet<bool>(
      context,
      title: title,
      subtitle: message,
      builder: (context) => SheetActions(
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        danger: danger,
        onConfirm: () => Navigator.pop(context, true),
      ),
    ) ??
    false;

/// Lets the user pick one of [options]. Resolves to null when dismissed.
Future<T?> pickOptionSheet<T>(
  BuildContext context, {
  required String title,
  required List<(T value, String label)> options,
  required T? selected,
}) => showAppSheet<T>(
  context,
  title: title,
  builder: (context) => Column(
    spacing: 8,
    children: [
      for (final (value, label) in options)
        SurfaceCard(
          radius: AppRadius.sm,
          padding: const EdgeInsets.all(14),
          border: value == selected ? AppColors.primary : AppColors.border,
          onTap: () => Navigator.pop(context, value),
          child: Row(
            children: [
              Expanded(child: Text(label, style: AppTypography.geist(14))),
              SelectionDot(selected: value == selected, size: 18),
            ],
          ),
        ),
    ],
  ),
);

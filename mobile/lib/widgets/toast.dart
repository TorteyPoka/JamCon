import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_motion.dart';
import 'motion.dart';

enum ToastKind {
  info(Icons.info_outline_rounded),
  success(Icons.check_rounded),
  error(Icons.priority_high_rounded);

  const ToastKind(this.icon);

  final IconData icon;

  Color get color => switch (this) {
    info => AppColors.primary,
    success => AppColors.success,
    error => AppColors.danger,
  };
}

/// A short message that slides up over the page and leaves by itself.
void showToast(
  ScaffoldMessengerState messenger,
  String text, {
  SnackBarAction? action,
  ToastKind kind = ToastKind.info,
}) => messenger
  ..hideCurrentSnackBar()
  ..showSnackBar(
    SnackBar(
      content: _Toast(text: text, kind: kind),
      action: action,
      persist: false,
      duration: const Duration(seconds: 3),
    ),
  );

class _Toast extends StatelessWidget {
  const _Toast({required this.text, required this.kind});

  final String text;
  final ToastKind kind;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween(begin: 1.0, end: 0.0),
    duration: AppMotion.of(context, AppMotion.slow),
    curve: AppMotion.curve,
    builder: (_, value, child) => Transform.translate(
      offset: Offset(0, AppMotion.slide * value),
      child: child,
    ),
    child: Row(
      spacing: 12,
      children: [
        PopIn(
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: kind.color.withValues(alpha: .16),
              shape: BoxShape.circle,
            ),
            child: Icon(kind.icon, size: 16, color: kind.color),
          ),
        ),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

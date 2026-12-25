import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme/app_typography.dart';
import '../services/backend/backend.dart';
import 'app_button.dart';
import 'app_sheet.dart';
import 'menu_rows.dart';
import 'toast.dart';

export 'toast.dart' show ToastKind;

void showMessage(
  BuildContext context,
  String text, {
  SnackBarAction? action,
  ToastKind kind = ToastKind.info,
}) =>
    showToast(ScaffoldMessenger.of(context), text, action: action, kind: kind);

/// Runs [action] and shows [done], or what went wrong. Returns whether it
/// worked.
Future<bool> runAction(
  BuildContext context,
  Future<void> Function() action, {
  String? done,
}) async {
  try {
    await action();
    if (done != null && context.mounted)
      showMessage(context, done, kind: ToastKind.success);
    return true;
  } catch (e) {
    debugPrint('Action failed: $e');
    if (context.mounted)
      showMessage(context, describeError(e), kind: ToastKind.error);
    return false;
  }
}

Future<void> copyText(BuildContext context, String text, String message) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) showMessage(context, message, kind: ToastKind.success);
}

/// A sheet with one or more facts and a button that copies [copy].
Future<void> showInfoSheet(
  BuildContext context, {
  required String title,
  String? subtitle,
  required List<(String icon, String text)> lines,
  String? copy,
  String copyLabel = 'Copy',
}) => showAppSheet<void>(
  context,
  title: title,
  subtitle: subtitle,
  builder: (sheet) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: [
      for (final (icon, text) in lines)
        IconLine(
          icon: icon,
          text: text,
          style: AppTypography.geist(13, height: 1.4),
        ),
      const SizedBox(height: 2),
      AppButton(
        copy == null ? 'Close' : copyLabel,
        onPressed: () {
          Navigator.pop(sheet);
          if (copy != null) copyText(context, copy, 'Copied');
        },
      ),
    ],
  ),
);

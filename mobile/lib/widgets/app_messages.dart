import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme/app_typography.dart';
import 'app_button.dart';
import 'app_sheet.dart';
import 'menu_rows.dart';

void showMessage(BuildContext context, String text, {SnackBarAction? action}) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          action: action,
          persist: false,
          duration: const Duration(seconds: 3),
        ),
      );

Future<void> copyText(BuildContext context, String text, String message) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) showMessage(context, message);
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

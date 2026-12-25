import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../widgets/app_button.dart';
import 'notebook_background.dart';

/// The ruled-paper title bar of JamNotes.
class NotebookHeader extends StatelessWidget {
  const NotebookHeader({super.key, required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 51,
    child: NotebookBackground(
      widthFactor: 1.2383,
      leftFactor: -.1347,
      topFactor: -254.6 / 390,
      child: Stack(
        children: [
          Positioned(
            left: 15,
            top: 9,
            child: AppBackButton(
              color: AppColors.primary,
              border: null,
              onPressed: onBack,
            ),
          ),
          Positioned(
            left: 56,
            right: 56,
            top: 13,
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.sora(20, color: Colors.black),
            ),
          ),
        ],
      ),
    ),
  );
}

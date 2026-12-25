import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../widgets/app_button.dart';
import 'jam_notes_preview.dart';

/// The ruled-paper title bar of JamNotes.
class NotebookHeader extends StatelessWidget {
  const NotebookHeader({super.key, required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 51,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.accentSurface, AppColors.background],
        ),
      ),
      child: CustomPaint(
        painter: const NoteRulesPainter(17),
        child: Stack(
          children: [
            Positioned(
              left: 15,
              top: 9,
              child: AppBackButton(
                color: AppColors.primary,
                outlined: false,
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
                style: AppTypography.sora(20, color: AppColors.text),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

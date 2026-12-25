import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/booking.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/motion.dart';
import '../../../../widgets/surface_card.dart';

/// The notebook on the home page: what the artist wrote last, and a way to
/// go on writing it.
class JamNotesPreview extends StatelessWidget {
  const JamNotesPreview({super.key, required this.sessions});

  /// The sessions with a page in the notebook, the latest first.
  final List<Booking> sessions;

  @override
  Widget build(BuildContext context) {
    final db = DatabaseService.instance;
    bool written(String key) => db.noteText(key).trim().isNotEmpty;
    final session =
        sessions.where((b) => written(b.noteKey)).firstOrNull ??
        (written(DatabaseService.generalNote) ? null : sessions.firstOrNull);
    final key = session?.noteKey ?? DatabaseService.generalNote;
    final radius = BorderRadius.circular(AppRadius.lg);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: .25),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(1.2),
        child: SurfaceCard(
          color: const Color(0xFF18121F),
          border: null,
          radius: AppRadius.lg - 1.2,
          padding: const EdgeInsets.all(14),
          onTap: () => context.go(AppPaths.jamNotes),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Row(
                spacing: 12,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: AppColors.brandGradient,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: const SoundBars(),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text('JamNotes', style: AppTypography.sora(15)),
                        Text(
                          session == null
                              ? 'My songs and ideas'
                              : '${session.studioName} · '
                                    '${Format.shortDate(session.day)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.geist(
                            12,
                            color: AppColors.textSecondaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const AppIcon(
                    'chevron_right',
                    size: 14,
                    color: AppColors.textSecondaryDark,
                  ),
                ],
              ),
              NotePaper(text: db.noteText(key)),
              AppButton(
                written(key) ? 'Keep Writing' : 'Write a Note',
                height: 42,
                fontSize: 13,
                onPressed: () => context.go(AppPaths.note(key)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The last lines of a note on ruled paper.
class NotePaper extends StatelessWidget {
  const NotePaper({super.key, required this.text, this.lines = 3});

  final String text;
  final int lines;

  static const _lineHeight = 24.0;

  @override
  Widget build(BuildContext context) {
    final written = [
      for (final line in text.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    final shown = written.skip(
      written.length > lines ? written.length - lines : 0,
    );
    final style = AppTypography.geist(13);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: ColoredBox(
        color: Colors.white.withValues(alpha: .05),
        child: CustomPaint(
          painter: const NoteRulesPainter(_lineHeight),
          child: SizedBox(
            height: _lineHeight * lines + 8,
            child: Padding(
              padding: const EdgeInsets.only(left: 30, right: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (shown.isEmpty)
                    _line(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 2,
                        children: [
                          Flexible(
                            child: Text(
                              'A riff, a lyric, a chord',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: style.copyWith(
                                color: AppColors.textSecondaryDark,
                              ),
                            ),
                          ),
                          const _Cursor(),
                        ],
                      ),
                    ),
                  for (final line in shown)
                    _line(
                      Text(
                        line,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: style,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Widget _line(Widget child) => SizedBox(
    height: _lineHeight,
    child: Align(alignment: const Alignment(-1, .5), child: child),
  );
}

/// Blinks where the artist would start to write.
class _Cursor extends StatelessWidget {
  const _Cursor();

  @override
  Widget build(BuildContext context) => Looping(
    duration: const Duration(seconds: 1),
    builder: (_, value) => Opacity(
      opacity: value < .5 ? 1 : 0,
      child: Container(width: 2, height: 15, color: AppColors.secondary),
    ),
  );
}

/// The lines of the paper and its margin.
class NoteRulesPainter extends CustomPainter {
  const NoteRulesPainter(this.lineHeight);

  final double lineHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final rule = Paint()..color = Colors.white.withValues(alpha: .09);
    for (var y = lineHeight; y < size.height; y += lineHeight) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), rule);
    }
    canvas.drawRect(
      Rect.fromLTWH(20, 0, 1.5, size.height),
      Paint()..color = AppColors.secondary.withValues(alpha: .6),
    );
  }

  @override
  bool shouldRepaint(NoteRulesPainter old) => old.lineHeight != lineHeight;
}

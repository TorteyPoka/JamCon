import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/router/navigation.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/motion.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/surface_card.dart';
import '../widgets/jam_notes_preview.dart';
import '../widgets/notebook_header.dart';

/// The artist's notebook: a page for general notes and one for each session.
class JamNotesScreen extends StatelessWidget {
  const JamNotesScreen({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: DatabaseService.instance,
    builder: (context, _) {
      final db = DatabaseService.instance;
      final user = AuthService.instance.currentUser;
      if (user == null) return const SizedBox.shrink();
      final sessions = db.sessionsWithNotes(user.id);
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              NotebookHeader(
                title: 'JamNotes',
                onBack: () => context.popOr(AppPaths.home),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: ContentWidth(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 12,
                        children: [
                          for (final (i, part) in [
                            const _NoteCard(
                              title: 'My songs and ideas',
                              noteKey: DatabaseService.generalNote,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Jamming Sessions',
                              style: AppTypography.sora(16),
                            ),
                            if (sessions.isEmpty)
                              Text(
                                'Each studio you book gets its own page here.',
                                style: AppTypography.geist(
                                  13,
                                  color: AppColors.textSecondaryDark,
                                ),
                              ),
                            for (final booking in sessions)
                              _NoteCard(
                                title: booking.studioName,
                                subtitle:
                                    '${Format.relativeDate(booking.day)} · '
                                    '${booking.slot.shortRange}',
                                noteKey: booking.noteKey,
                              ),
                          ].indexed)
                            Reveal(index: i, child: part),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.title, this.subtitle, required this.noteKey});

  final String title;
  final String? subtitle;
  final String noteKey;

  @override
  Widget build(BuildContext context) {
    final text = DatabaseService.instance.noteText(noteKey).trim();
    return SurfaceCard(
      radius: AppRadius.card,
      padding: const EdgeInsets.all(14),
      onTap: () => context.push(AppPaths.note(noteKey)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Text(title, style: AppTypography.sora(14)),
          if (subtitle != null)
            Text(
              subtitle!,
              style: AppTypography.geist(12, color: AppColors.primary),
            ),
          const SizedBox(height: 2),
          NotePaper(text: text, lines: text.isEmpty ? 1 : 3),
        ],
      ),
    );
  }
}

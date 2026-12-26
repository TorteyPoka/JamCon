import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/app_clock.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/booking.dart';
import '../../../../models/studio.dart';
import '../../../../models/studio_shift.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/progress_motion.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/motion.dart';
import '../../../../widgets/route_button.dart';
import '../../../../widgets/status_badge.dart';
import '../../../../widgets/surface_card.dart';
import '../../../../widgets/user_avatar.dart';
import '../../../community/presentation/widgets/feedback_sheets.dart';
import '../../../community/presentation/widgets/stars.dart';
import '../../../studios/presentation/widgets/studio_cards.dart';
import '../widgets/jam_notes_preview.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    _loadToday();
  }

  bool _loading = true;

  Future<void> _loadToday() async {
    try {
      await DatabaseService.instance.loadOpenStudios(AppClock.today);
    } catch (e) {
      debugPrint('Loading shifts failed: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _refresh() async {
    await AuthService.instance.refresh();
    await _loadToday();
  }

  static void _openStudio(BuildContext context, Studio studio) {
    DatabaseService.instance.markViewed(studio.id);
    context.push(AppPaths.studio(studio.id));
  }

  static void _showReminders(BuildContext context, Booking? next) {
    showInfoSheet(
      context,
      title: 'Reminders',
      subtitle: next == null
          ? 'You have no upcoming sessions.'
          : 'Your next session',
      lines: [
        if (next != null) ...[
          ('map_pin', '${next.studioName}, ${next.room}'),
          ('calendar', Format.relativeDate(next.day)),
          ('alarm_clock', next.slot.range),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      DatabaseService.instance,
      AuthService.instance,
    ]),
    builder: (context, _) {
      final user = AuthService.instance.currentUser;
      if (user == null) return const SizedBox.shrink();
      final db = DatabaseService.instance;
      final next = db.nextBooking(user.id);
      final recent = db.lastViewed;
      final toRate = db.sessionToRate(user.id);
      final popular = db.popularStudios;
      final saved = db.bookmarkedStudios;

      return AppPage(
        maxWidth: AppBreakpoints.wideContentWidth,
        padding: const EdgeInsets.only(bottom: 16),
        onRefresh: _refresh,
        ambient: true,
        header: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => context.go(AppPaths.profile),
                child: UserAvatar.of(user, size: 40),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      'Hey, ${user.firstName}!',
                      style: AppTypography.geist(
                        12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      "Let's make some noise",
                      style: AppTypography.sora(15),
                    ),
                  ],
                ),
              ),
              CircleIconButton(
                tooltip: 'Reminders',
                size: 40,
                icon: const AppIcon('alarm_clock', size: 18),
                onPressed: () => _showReminders(context, next),
              ),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (next != null) ...[
              Reveal(
                index: 1,
                child: _Section(
                  title: 'Upcoming Booking',
                  child: _UpcomingCard(
                    booking: next,
                    studio: db.studioById(next.studioId),
                    onTap: () => context.push(AppPaths.booking(next.id)),
                  ),
                ),
              ),
              const SizedBox(height: 21),
            ],
            if (toRate != null) ...[
              Reveal(
                index: 1,
                child: _Section(
                  title: 'How Was Your Last Jam?',
                  child: _RateCard(booking: toRate),
                ),
              ),
              const SizedBox(height: 21),
            ],
            Reveal(
              index: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: JamNotesPreview(sessions: db.sessionsWithNotes(user.id)),
              ),
            ),
            const SizedBox(height: 20),
            Reveal(
              index: 3,
              child: _OpenToday(studios: popular, loading: _loading),
            ),
            Reveal(
              index: 4,
              child: _PopularStudios(
                studios: popular.take(10).toList(),
                onOpen: (studio) => _openStudio(context, studio),
              ),
            ),
            if (saved.isNotEmpty) ...[
              const SizedBox(height: 25),
              Reveal(
                index: 5,
                child: _Section(
                  title: 'Saved Studios',
                  child: Column(
                    spacing: 8,
                    children: [
                      for (final studio in saved)
                        StudioRow(
                          studio: studio,
                          onTap: () => _openStudio(context, studio),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            if (recent != null) ...[
              const SizedBox(height: 25),
              Reveal(
                index: 6,
                child: _Section(
                  title: 'Recently Viewed',
                  child: StudioRow(
                    studio: recent,
                    onTap: () => _openStudio(context, recent),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(title, style: AppTypography.sora(16)),
        child,
      ],
    ),
  );
}

class _UpcomingCard extends StatelessWidget {
  const _UpcomingCard({
    required this.booking,
    required this.studio,
    required this.onTap,
  });

  final Booking booking;
  final Studio? studio;
  final VoidCallback onTap;

  /// `Starts in 3 h`
  String? get _countdown {
    final left = booking.start.difference(AppClock.now());
    if (left.isNegative) return null;
    return left.inHours >= 48
        ? 'Starts in ${left.inDays} days'
        : left.inHours > 0
        ? 'Starts in ${left.inHours} h'
        : 'Starts in ${left.inMinutes} min';
  }

  @override
  Widget build(BuildContext context) => AnimatedBorder(
    radius: AppRadius.md,
    child: SurfaceCard(
      outlined: false,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.accentSurface, AppColors.surface],
        stops: [0, .75],
      ),
      onTap: onTap,
      child: Column(
        spacing: 16,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(booking.studioName, style: AppTypography.sora(16)),
                    Text(
                      booking.roomAndSession,
                      style: AppTypography.geist(
                        12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                booking.status.label.toUpperCase(),
                color: StatusBadge.colorOf(booking.status),
                fontSize: 11,
              ),
            ],
          ),
          const CardLine(),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 8,
              children: [
                _fact('calendar', Format.relativeDate(booking.day)),
                _fact('alarm_clock', booking.slot.range),
              ],
            ),
          ),
          if (_countdown case final countdown?)
            SizedBox(
              width: double.infinity,
              child: Row(
                spacing: 6,
                children: [
                  Text(
                    countdown,
                    style: AppTypography.sora(13, color: AppColors.secondary),
                  ),
                ],
              ),
            ),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: AppButton(
                  'Ticket',
                  height: 44,
                  fontSize: 13,
                  style: AppButtonStyle.surface,
                  onPressed: () => context.push(AppPaths.ticket(booking.id)),
                ),
              ),
              Expanded(
                child: AppButton(
                  'Notes',
                  height: 44,
                  fontSize: 13,
                  style: AppButtonStyle.surface,
                  onPressed: () => context.push(AppPaths.note(booking.noteKey)),
                ),
              ),
            ],
          ),
          if (studio case final studio?) BestRouteButton(studio: studio),
        ],
      ),
    ),
  );

  Widget _fact(String icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 8,
    children: [
      AppIcon(icon, size: 16, color: AppColors.primary),
      Text(text, style: AppTypography.geist(13)),
    ],
  );
}

/// Asks for a rating with one tap.
class _RateCard extends StatelessWidget {
  const _RateCard({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    child: Column(
      spacing: 8,
      children: [
        Text(
          'Rate ${booking.studioName}, ${Format.shortDate(booking.day)}',
          textAlign: TextAlign.center,
          style: AppTypography.geist(13),
        ),
        StarPicker(
          rating: 0,
          onChanged: (stars) => showRatingSheet(context, booking, stars: stars),
        ),
      ],
    ),
  );
}

/// Studios with a free shift later today. Tapping a shift starts its booking.
class _OpenToday extends StatelessWidget {
  const _OpenToday({required this.studios, required this.loading});

  final List<Studio> studios;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final today = AppClock.today;
    final open = [
      for (final studio in studios)
        if ([
              for (final shift in StudioShift.values)
                if (DatabaseService.instance.isShiftOpen(studio, today, shift))
                  shift,
            ]
            case final shifts when shifts.isNotEmpty)
          (studio, shifts),
    ];
    final waiting = loading && open.isEmpty && studios.isNotEmpty;
    if (open.isEmpty && !waiting) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('Free Today', style: AppTypography.sora(16)),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                if (waiting)
                  for (var i = 0; i < 3; i++)
                    const Skeleton(width: 220, height: 80),
                for (final (studio, shifts) in open.take(10))
                  _card(context, studio, shifts),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, Studio studio, List<StudioShift> shifts) =>
      SizedBox(
        width: 220,
        child: SurfaceCard(
          radius: AppRadius.card,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Text(
                studio.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.sora(13),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final shift in shifts)
                    SurfaceCard(
                      radius: AppRadius.xs,
                      color: AppColors.primaryTint,
                      border: AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      onTap: () =>
                          context.push(AppPaths.book(studio.id, shift: shift)),
                      child: Text(
                        shift.shortRange,
                        style: AppTypography.geist(11),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
}

class _PopularStudios extends StatelessWidget {
  const _PopularStudios({required this.studios, required this.onOpen});

  final List<Studio> studios;
  final ValueChanged<Studio> onOpen;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 12,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Popular Studios', style: AppTypography.sora(16)),
            TextLink(
              'See All',
              onPressed: () => context.go(AppPaths.studios),
              style: AppTypography.geist(
                13,
                weight: FontWeight.w500,
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
      ),
      SizedBox(
        width: double.infinity,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            spacing: 14,
            children: [
              for (final studio in studios)
                StudioCard(studio: studio, onTap: () => onOpen(studio)),
            ],
          ),
        ),
      ),
    ],
  );
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/booking.dart';
import '../../../../models/studio.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/motion.dart';
import '../../../../widgets/app_image.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/segmented_tabs.dart';
import '../../../../widgets/status_badge.dart';
import '../../../../widgets/surface_card.dart';
import '../../../../widgets/tile_grid.dart';

class MyBookingsScreen extends StatelessWidget {
  const MyBookingsScreen({super.key, required this.showPast});

  final bool showPast;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: DatabaseService.instance,
    builder: (context, _) {
      final user = AuthService.instance.currentUser;
      final all = user == null
          ? <Booking>[]
          : DatabaseService.instance.bookingsForArtist(user.id);
      final bookings = showPast ? _past(all) : _upcoming(all);

      return AppPage(
        maxWidth: AppBreakpoints.wideContentWidth,
        header: Column(
          children: [
            const ScreenHeader('My Bookings'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedTabs(
                labels: const ['Upcoming', 'Past Jams'],
                selected: showPast ? 1 : 0,
                onChanged: (i) => context.go(
                  i == 0 ? AppPaths.bookings : AppPaths.pastBookings,
                ),
              ),
            ),
          ],
        ),
        child: bookings.isEmpty
            ? _Empty(showPast: showPast)
            : TileGrid(
                minTileWidth: 340,
                children: [
                  for (final (i, booking) in bookings.indexed)
                    Reveal(
                      index: i,
                      child: _BookingCard(
                        booking: booking,
                        highlighted: i == 0 && booking.status.isActive,
                      ),
                    ),
                ],
              ),
      );
    },
  );

  static List<Booking> _past(List<Booking> all) =>
      all.where((b) => b.status == BookingStatus.completed).toList()
        ..sort((a, b) => DatabaseService.byStart(b, a));

  /// Soonest first, with cancelled sessions at the end.
  static List<Booking> _upcoming(List<Booking> all) {
    final rest = all.where((b) => b.status != BookingStatus.completed).toList()
      ..sort(DatabaseService.byStart);
    return [
      ...rest.where((b) => !b.status.isReleased),
      ...rest.where((b) => b.status.isReleased),
    ];
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({required this.booking, required this.highlighted});

  final Booking booking;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final studio = DatabaseService.instance.studioById(booking.studioId);
    final status = booking.status;
    return Opacity(
      opacity: status.isReleased ? .5 : 1,
      child: SurfaceCard(
        border: highlighted ? AppColors.primary : AppColors.border,
        onTap: () => context.push(AppPaths.booking(booking.id)),
        child: Column(
          spacing: 14,
          children: [
            Row(
              children: [
                if (studio != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: AppImage(studio.thumbnail, width: 48, height: 48),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        booking.studioName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.sora(15),
                      ),
                      Text(
                        [?studio?.area, booking.room].join(' · '),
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
                const SizedBox(width: 8),
                StatusBadge(
                  status.label.toUpperCase(),
                  color: StatusBadge.colorOf(status),
                ),
              ],
            ),
            const CardLine(),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${Format.shortDate(booking.day)} · '
                    '${booking.slot.shortRange}',
                    style: AppTypography.geist(13),
                  ),
                ),
                _price(studio),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _price(Studio? studio) => switch (booking.status) {
    BookingStatus.rejected || BookingStatus.cancelled => Text(
      'Refunded',
      style: AppTypography.geist(13, color: AppColors.textSecondaryDark),
    ),
    BookingStatus.pending when studio != null => Text(
      '${Format.taka(studio.ratePerHour)}/hr',
      style: AppTypography.sora(13),
    ),
    _ => Text(
      '${Format.taka(booking.advanceAmount)} Paid',
      style: AppTypography.sora(13, color: AppColors.secondary),
    ),
  };
}

class _Empty extends StatelessWidget {
  const _Empty({required this.showPast});

  final bool showPast;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Column(
      spacing: 16,
      children: [
        Text(
          showPast ? 'No past jams yet.' : 'No upcoming bookings.',
          style: AppTypography.geist(14, color: AppColors.textSecondaryDark),
        ),
        SizedBox(
          width: 200,
          child: AppButton(
            'Find a Studio',
            height: 44,
            onPressed: () => context.go(AppPaths.studios),
          ),
        ),
      ],
    ),
  );
}

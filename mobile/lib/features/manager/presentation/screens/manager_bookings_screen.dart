import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/booking.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/motion.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/app_sheet.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/segmented_tabs.dart';
import '../../../../widgets/status_badge.dart';
import '../../../../widgets/surface_card.dart';
import '../../../../widgets/tile_grid.dart';
import '../../../../widgets/user_avatar.dart';

enum ManagerBookingsTab { active, past }

/// Active jams and history. The design's requests are gone because a paid
/// booking is confirmed right away.
class ManagerBookingsScreen extends StatefulWidget {
  const ManagerBookingsScreen({super.key, required this.tab});

  final ManagerBookingsTab tab;

  @override
  State<ManagerBookingsScreen> createState() => _ManagerBookingsScreenState();
}

class _ManagerBookingsScreenState extends State<ManagerBookingsScreen> {
  String? _room;

  Future<void> _filter(List<Booking> all) async {
    final picked = await pickOptionSheet<(String?,)>(
      context,
      title: 'Filter by Room',
      selected: (_room,),
      options: [
        ((null,), 'All rooms'),
        for (final room in {for (final b in all) b.room}) ((room,), room),
      ],
    );
    if (picked != null && mounted) setState(() => _room = picked.$1);
  }

  Future<void> _openActive(Booking booking) async {
    if (booking.status != BookingStatus.inProgress) {
      context.push(AppPaths.verify(booking.reference));
      return;
    }
    final ended = await confirmSheet(
      context,
      title: 'End Session?',
      message: '${booking.artistName}, ${booking.roomAndSession}',
      cancelLabel: 'Keep Going',
      confirmLabel: 'End Session',
    );
    if (!ended || !mounted) return;
    await runAction(
      context,
      () => DatabaseService.instance.completeSession(booking),
      done: 'Session completed',
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: DatabaseService.instance,
    builder: (context, _) {
      final user = AuthService.instance.currentUser;
      if (user == null) return const SizedBox.shrink();
      final db = DatabaseService.instance;
      final all = db.bookingsForStudio(db.studioForOwner(user).id);
      final bookings =
          all
              .where((b) => _belongs(b) && (_room == null || b.room == _room))
              .toList()
            ..sort(
              widget.tab == ManagerBookingsTab.past
                  ? (a, b) => DatabaseService.byStart(b, a)
                  : _nextFirst,
            );

      return AppPage(
        maxWidth: AppBreakpoints.wideContentWidth,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        header: Column(
          children: [
            ScreenHeader(
              'Studio Bookings',
              fontSize: 20,
              trailing: CircleIconButton(
                tooltip: 'Filter by room',
                size: 32,
                icon: AppIcon(
                  'sliders_horizontal',
                  size: 16,
                  color: _room == null ? Colors.white : AppColors.primary,
                ),
                onPressed: () => _filter(all),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: SegmentedTabs(
                labels: const ['Active Jams', 'History'],
                selected: widget.tab.index,
                onChanged: (i) {
                  _room = null;
                  context.go(
                    '${AppPaths.managerBookings}'
                    '?tab=${ManagerBookingsTab.values[i].name}',
                  );
                },
              ),
            ),
          ],
        ),
        child: bookings.isEmpty
            ? _Empty(tab: widget.tab, filtered: _room != null)
            : TileGrid(
                minTileWidth: 340,
                spacing: 12,
                children: [
                  for (final (i, booking) in bookings.indexed)
                    Reveal(
                      index: i,
                      child: _JamCard(
                        booking: booking,
                        onTap: booking.status.isActive
                            ? () => _openActive(booking)
                            : null,
                      ),
                    ),
                ],
              ),
      );
    },
  );

  /// Live sessions, then the coming ones, then those that are done.
  static int _nextFirst(Booking a, Booking b) {
    int rank(Booking booking) => switch (booking.status) {
      BookingStatus.inProgress => 0,
      BookingStatus.completed => 2,
      _ => 1,
    };
    final order = rank(a) - rank(b);
    return order != 0 ? order : DatabaseService.byStart(a, b);
  }

  bool _belongs(Booking booking) => switch (widget.tab) {
    // Yesterday's finished sessions stay here for a last look.
    ManagerBookingsTab.active =>
      booking.status.isActive ||
          (booking.status == BookingStatus.completed &&
              Format.dayOffset(booking.day) >= -1),
    ManagerBookingsTab.past =>
      booking.status == BookingStatus.completed || booking.status.isReleased,
  };
}

class _JamCard extends StatelessWidget {
  const _JamCard({required this.booking, required this.onTap});

  final Booking booking;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final status = booking.status;
    final color = StatusBadge.colorOf(status);
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      border: status == BookingStatus.inProgress
          ? AppColors.secondary
          : AppColors.border,
      onTap: onTap,
      child: Column(
        spacing: 12,
        children: [
          Row(
            children: [
              UserAvatar(
                size: 38,
                photo: UserAvatar.asset(booking.artistPhoto),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(booking.artistName, style: AppTypography.sora(14)),
                    Text(
                      booking.roomAndSession,
                      style: AppTypography.geist(
                        12,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                status.label.toUpperCase(),
                color: color,
                weight: FontWeight.w700,
                icon: status == BookingStatus.completed
                    ? AppIcon('check', size: 10, color: color)
                    : null,
              ),
            ],
          ),
          const CardLine(),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_day(booking.day)} · ${booking.slot.range}',
                  style: AppTypography.geist(
                    12,
                    color: AppColors.textSecondaryDark,
                  ),
                ),
              ),
              StatusBadge(
                booking.reference,
                color: Colors.white,
                fill: const Color(0x0DFFFFFF),
                fontSize: 11,
                weight: FontWeight.w700,
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _day(DateTime day) => switch (Format.dayOffset(day)) {
    0 => 'Today',
    1 => 'Tomorrow',
    -1 => 'Yesterday',
    _ => Format.shortDate(day),
  };
}

class _Empty extends StatelessWidget {
  const _Empty({required this.tab, required this.filtered});

  final ManagerBookingsTab tab;
  final bool filtered;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Center(
      child: Text(
        filtered
            ? 'No bookings for this room.'
            : switch (tab) {
                ManagerBookingsTab.active => 'No active jams.',
                ManagerBookingsTab.past => 'No past bookings yet.',
              },
        style: AppTypography.geist(14, color: AppColors.textSecondaryDark),
      ),
    ),
  );
}

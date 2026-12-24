import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/booking.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/database_service.dart';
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

enum ManagerBookingsTab { requests, active, past }

/// Requests, active jams and history. The titles differ between the tabs as
/// they do in the design.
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

  Future<void> _accept(Booking booking) async {
    final confirmed = await showAppSheet<bool>(
      context,
      title: 'Accept Booking?',
      subtitle: 'Accepting will reserve the shift and notify the artist.',
      builder: (_) => _AcceptDetails(booking: booking),
    );
    if (!(confirmed ?? false) || !mounted) return;
    final db = DatabaseService.instance;
    if (db.isSlotBooked(booking.studioId, booking.date, booking.shift)) {
      return showMessage(context, 'Another booking already holds this shift.');
    }
    db.answerRequest(booking, accept: true);
    showMessage(context, '${booking.artistName} is confirmed');
  }

  Future<void> _reject(Booking booking) async {
    final confirmed = await confirmSheet(
      context,
      title: 'Reject Request?',
      message: '${booking.artistName} gets the advance back.',
      confirmLabel: 'Reject',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    DatabaseService.instance.answerRequest(booking, accept: false);
    showMessage(context, 'Request rejected');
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
    DatabaseService.instance.updateBookingStatus(
      booking,
      BookingStatus.completed,
    );
    showMessage(context, 'Session completed');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: DatabaseService.instance,
    builder: (context, _) {
      final user = AuthService.instance.currentUser;
      if (user == null) return const SizedBox.shrink();
      final db = DatabaseService.instance;
      final all = db.bookingsForStudio(db.studioForOwner(user).id);
      final requests = widget.tab == ManagerBookingsTab.requests;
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
        padding: requests
            ? const EdgeInsets.all(16)
            : const EdgeInsets.fromLTRB(16, 0, 16, 16),
        header: Column(
          children: [
            if (requests)
              const ScreenHeader('My Bookings')
            else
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
              padding: EdgeInsets.fromLTRB(16, 0, 16, requests ? 8 : 12),
              child: SegmentedTabs(
                labels: [
                  'Requests',
                  'Active Jams',
                  requests ? 'Past' : 'History',
                ],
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
                spacing: requests ? 14 : 12,
                children: [
                  for (final booking in bookings)
                    if (requests)
                      _RequestCard(
                        booking: booking,
                        onAccept: () => _accept(booking),
                        onReject: () => _reject(booking),
                      )
                    else
                      _JamCard(
                        booking: booking,
                        onTap: booking.status.isActive
                            ? () => _openActive(booking)
                            : null,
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
    ManagerBookingsTab.requests => booking.status == BookingStatus.pending,
    // Yesterday's finished sessions stay here for a last look.
    ManagerBookingsTab.active =>
      booking.status.isActive ||
          (booking.status == BookingStatus.completed &&
              Format.dayOffset(booking.day) >= -1),
    ManagerBookingsTab.past =>
      booking.status == BookingStatus.completed || booking.status.isReleased,
  };
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.booking,
    required this.onAccept,
    required this.onReject,
  });

  final Booking booking;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    child: Column(
      spacing: 14,
      children: [
        Row(
          children: [
            UserAvatar(size: 44, photo: UserAvatar.asset(booking.artistPhoto)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(booking.artistName, style: AppTypography.sora(15)),
                  Text(
                    booking.room,
                    style: AppTypography.geist(
                      12,
                      color: AppColors.textSecondaryDark,
                    ),
                  ),
                ],
              ),
            ),
            StatusBadge('PENDING', color: StatusBadge.colorOf(booking.status)),
          ],
        ),
        const CardLine(),
        Row(
          children: [
            Expanded(
              child: Text(
                '${Format.shortDate(booking.day)} · ${booking.slot.shortRange}',
                style: AppTypography.geist(13),
              ),
            ),
            Text(
              'Requested ${Format.ago(booking.createdAt)}',
              style: AppTypography.geist(
                11,
                color: AppColors.textSecondaryDark,
              ),
            ),
          ],
        ),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: AppButton(
                'Reject',
                height: 36,
                fontSize: 13,
                style: AppButtonStyle.danger,
                onPressed: onReject,
              ),
            ),
            Expanded(
              child: AppButton(
                'Accept',
                height: 36,
                fontSize: 13,
                onPressed: onAccept,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _AcceptDetails extends StatelessWidget {
  const _AcceptDetails({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 20,
    children: [
      SurfaceCard(
        color: AppColors.backgroundDark,
        border: null,
        radius: AppRadius.sm,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipOval(
                  child: booking.artistPhoto == null
                      ? const ColoredBox(
                          color: Colors.white,
                          child: SizedBox(width: 28, height: 20),
                        )
                      : Image.asset(
                          booking.artistPhoto!,
                          width: 28,
                          height: 20,
                          fit: BoxFit.cover,
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    booking.artistName,
                    style: AppTypography.sora(14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${booking.room} · ${booking.studioName}',
              style: AppTypography.geist(
                12,
                color: AppColors.textSecondaryDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${Format.shortDate(booking.day)} · ${booking.slot.shortRange}',
              style: AppTypography.geist(12, weight: FontWeight.w600),
            ),
          ],
        ),
      ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          const AppIcon('info', size: 16, color: AppColors.primary),
          Expanded(
            child: Text(
              'An authorization pin will be auto-generated and sent to '
              '${booking.artistName.split(' ').first} for room entry check-in.',
              style: AppTypography.geist(
                11,
                height: 1.4,
                color: AppColors.textSecondaryDark,
              ),
            ),
          ),
        ],
      ),
      SheetActions(
        confirmLabel: 'Confirm',
        onConfirm: () => Navigator.pop(context, true),
      ),
    ],
  );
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
                ManagerBookingsTab.requests => 'No requests waiting.',
                ManagerBookingsTab.active => 'No active jams.',
                ManagerBookingsTab.past => 'No past bookings yet.',
              },
        style: AppTypography.geist(14, color: AppColors.textSecondaryDark),
      ),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/app_clock.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/app_user.dart';
import '../../../../models/booking.dart';
import '../../../../models/revenue.dart';
import '../../../../models/studio.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/status_badge.dart';
import '../../../../widgets/surface_card.dart';
import '../../../../widgets/tile_grid.dart';
import '../../../../widgets/user_avatar.dart';

class ManagerDashboardScreen extends StatelessWidget {
  const ManagerDashboardScreen({super.key});

  static void _showNotifications(BuildContext context, List<Booking> pending) {
    showInfoSheet(
      context,
      title: 'Notifications',
      subtitle: pending.isEmpty
          ? 'You are all caught up.'
          : 'Requests waiting for your answer',
      lines: [
        for (final booking in pending)
          (
            'calendar',
            '${booking.artistName}, ${Format.shortDate(booking.day)}, '
                '${booking.slot.shortRange}',
          ),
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
      final studio = db.studioForOwner(user);
      final bookings = db.bookingsForStudio(studio.id);
      final active = bookings.where((b) => b.status.isActive).toList();
      final pending = bookings
          .where((b) => b.status == BookingStatus.pending)
          .toList();
      final today = active.where((b) => Format.dayOffset(b.day) == 0).toList()
        ..sort(DatabaseService.byStart);
      final activity = db.activityFor(studio.id);

      return AppPage(
        maxWidth: AppBreakpoints.wideContentWidth,
        padding: const EdgeInsets.fromLTRB(16, 9, 16, 16),
        header: _Header(
          user: user,
          studio: studio,
          onBell: () => _showNotifications(context, pending),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _RevenueCard(
              studioId: studio.id,
              onTap: () => context.go(AppPaths.revenue),
            ),
            const SizedBox(height: 25),
            Row(
              spacing: 10,
              children: [
                _StatCard(
                  label: 'Active Books',
                  value: '${active.length}',
                  color: AppColors.primary,
                  onTap: () => context.go(AppPaths.activeJams),
                ),
                _StatCard(
                  label: 'Pending Req',
                  value: '${pending.length}',
                  color: AppColors.secondary,
                  onTap: () => context.go(AppPaths.requests),
                ),
                _StatCard(
                  label: 'Today Sess',
                  value: '${today.length}',
                  color: Colors.white,
                  onTap: () => context.push(AppPaths.shifts),
                ),
              ],
            ),
            const SizedBox(height: 29),
            Text("Today's Schedule", style: AppTypography.sora(15)),
            const SizedBox(height: 12),
            if (today.isEmpty)
              const _Muted('No sessions today.')
            else
              TileGrid(
                minTileWidth: 340,
                spacing: 10,
                children: [
                  for (final booking in today) _ScheduleRow(booking: booking),
                ],
              ),
            const SizedBox(height: 29),
            Text('Recent Activity', style: AppTypography.sora(15)),
            const SizedBox(height: 12),
            if (activity.isEmpty)
              const _Muted('Nothing yet.')
            else
              Column(
                spacing: 8,
                children: [
                  for (final entry in activity.take(5)) _ActivityRow(entry),
                ],
              ),
          ],
        ),
      );
    },
  );
}

class _Muted extends StatelessWidget {
  const _Muted(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTypography.geist(12, color: AppColors.textSecondaryDark),
  );
}

class _Header extends StatelessWidget {
  const _Header({
    required this.user,
    required this.studio,
    required this.onBell,
  });

  final AppUser user;
  final Studio studio;
  final VoidCallback onBell;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 21, 16, 12),
    child: Row(
      spacing: 12,
      children: [
        GestureDetector(
          onTap: () => context.go(AppPaths.managerProfile),
          child: UserAvatar.of(user, size: 40),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                'Hello, ${user.firstName}!',
                style: AppTypography.geist(
                  14,
                  color: AppColors.textSecondaryDark,
                ),
              ),
              Text(studio.name, style: AppTypography.sora(16)),
            ],
          ),
        ),
        CircleIconButton(
          tooltip: 'Notifications',
          size: 40,
          border: AppColors.border,
          icon: const AppIcon('bell', size: 18),
          onPressed: onBell,
        ),
      ],
    ),
  );
}

class _RevenueCard extends StatelessWidget {
  const _RevenueCard({required this.studioId, required this.onTap});

  final String studioId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final db = DatabaseService.instance;
    final now = AppClock.today;
    // Payouts go out on the 30th, or on the last day of February.
    final lastDay = DateTime(now.year, now.month + 1, 0).day;
    final payout = lastDay < 30 ? lastDay : 30;
    return SurfaceCard(
      border: AppColors.primary,
      onTap: onTap,
      child: Column(
        spacing: 16,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Revenue Summary', style: AppTypography.sora(15)),
              ),
              Text(
                'Payout ${Format.month(now)} $payout',
                style: AppTypography.geist(
                  12,
                  weight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const CardLine(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final (label, period, color) in const [
                ('Today', RevenuePeriod.today, Colors.white),
                ('This Week', RevenuePeriod.week, AppColors.secondary),
                ('This Month', RevenuePeriod.month, Colors.white),
              ])
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      label,
                      style: AppTypography.geist(
                        11,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                    Text(
                      Format.taka(db.revenue(studioId, period).total),
                      style: AppTypography.sora(
                        16,
                        weight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: SurfaceCard(
      radius: AppRadius.sm,
      border: null,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(
            value,
            style: AppTypography.sora(
              16,
              weight: FontWeight.w800,
              color: color,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: AppTypography.geist(
                11,
                color: AppColors.textSecondaryDark,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ScheduleRow extends StatelessWidget {
  const _ScheduleRow({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final live = booking.status == BookingStatus.inProgress;
    return SurfaceCard(
      radius: AppRadius.sm,
      border: null,
      padding: const EdgeInsets.all(12),
      onTap: () => context.push(AppPaths.verify(booking.reference)),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              color: live ? AppColors.primary : AppColors.textSecondaryDark,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(booking.roomAndSession, style: AppTypography.sora(13)),
                Text(
                  'Artist: ${booking.artistName}',
                  style: AppTypography.geist(
                    11,
                    color: AppColors.textSecondaryDark,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 4,
            children: [
              Text(
                booking.slot.shortRange,
                style: AppTypography.geist(11, weight: FontWeight.w600),
              ),
              if (live)
                const StatusBadge(
                  'LIVE',
                  color: AppColors.success,
                  padding: StatusBadge.tight,
                )
              else
                const StatusBadge(
                  'UPCOMING',
                  color: AppColors.textSecondaryDark,
                  fill: AppColors.border,
                  padding: StatusBadge.tight,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow(this.entry);

  final ActivityEntry entry;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      AppIcon(
        entry.accepted ? 'check' : 'x_circle',
        size: 16,
        color: entry.accepted ? AppColors.success : AppColors.danger,
      ),
      Expanded(
        child: Text.rich(
          TextSpan(
            text: entry.before,
            children: [
              TextSpan(
                text: entry.name,
                style: AppTypography.geist(12, weight: FontWeight.w600),
              ),
              TextSpan(text: entry.after),
            ],
          ),
          style: AppTypography.geist(12, color: AppColors.textSecondaryDark),
        ),
      ),
    ],
  );
}

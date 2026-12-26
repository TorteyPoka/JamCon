import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/router/navigation.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/app_clock.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/booking.dart';
import '../../../../models/studio.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/app_image.dart';
import '../../../community/presentation/widgets/feedback_sheets.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/app_sheet.dart';
import '../../../../widgets/menu_rows.dart';
import '../../../../widgets/route_button.dart';
import '../../../../widgets/status_badge.dart';
import '../../../../widgets/surface_card.dart';

class BookingDetailsScreen extends StatelessWidget {
  const BookingDetailsScreen({super.key, required this.booking});

  final Booking booking;

  Future<void> _cancel(BuildContext context) async {
    final advance = Format.taka(booking.advanceAmount);
    final refund = booking.status == BookingStatus.pending
        ? 'The studio has not confirmed it yet.'
        : booking.refundableAt(AppClock.now())
        ? 'You get the $advance advance back.'
        : 'The $advance advance is not refunded less than '
              '${AppConstants.refundNotice.inHours} hours before the session.';
    final confirmed = await confirmSheet(
      context,
      title: 'Cancel Booking?',
      message:
          '${booking.studioName}, ${Format.shortDate(booking.day)}. $refund',
      cancelLabel: 'Keep Booking',
      confirmLabel: 'Cancel Booking',
      danger: true,
    );
    if (!confirmed || !context.mounted) return;
    await runAction(
      context,
      () => DatabaseService.instance.cancelBooking(booking),
      done: 'Booking cancelled',
    );
  }

  void _contact(BuildContext context, Studio? studio) {
    final phone = studio?.phone ?? '';
    showInfoSheet(
      context,
      title: 'Contact Studio',
      subtitle: booking.studioName,
      lines: [
        if (phone.isNotEmpty)
          ('bell', phone)
        else
          ('info', 'This studio has not added a phone number.'),
        if (studio != null) ('map_pin', studio.place),
      ],
      copy: phone.isEmpty ? null : phone,
      copyLabel: 'Copy Phone Number',
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: DatabaseService.instance,
    builder: (context, _) {
      final studio = DatabaseService.instance.studioById(booking.studioId);
      final status = booking.status;
      final canCancel =
          status == BookingStatus.pending || status == BookingStatus.confirmed;
      return AppPage(
        behindStatusBar: true,
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            SizedBox(
              height: 180,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AppImage(
                    studio?.heroImages.first ?? 'assets/images/studio_hero.jpg',
                  ),
                  Positioned(
                    left: 16,
                    top: MediaQuery.paddingOf(context).top,
                    child: AppBackButton(
                      color: AppColors.overlayButton,
                      outlined: false,
                      onPressed: () => context.popOr(AppPaths.bookings),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 20,
                children: [
                  _title(),
                  SurfaceCard(
                    radius: AppRadius.card,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      spacing: 12,
                      children: [
                        IconLine(
                          icon: 'map_pin',
                          text: studio == null
                              ? booking.studioName
                              : studio.place,
                        ),
                        const CardLine(),
                        IconLine(
                          icon: 'calendar',
                          text:
                              '${Format.fullDate(booking.day)} · '
                              '${booking.slot.range}',
                        ),
                      ],
                    ),
                  ),
                  if (status.isActive || status == BookingStatus.completed)
                    _AccessCode(booking: booking),
                  if (status.isActive || status.isOver)
                    _actions(context, studio),
                  _payments(),
                  Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: AppButton(
                          'Contact Studio',
                          height: 44,
                          fontSize: 13,
                          style: AppButtonStyle.surface,
                          onPressed: () => _contact(context, studio),
                        ),
                      ),
                      if (canCancel)
                        Expanded(
                          child: AppButton(
                            'Cancel Booking',
                            height: 44,
                            fontSize: 13,
                            style: AppButtonStyle.dangerTinted,
                            onPressed: () => _cancel(context),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _actions(BuildContext context, Studio? studio) {
    final rated = DatabaseService.instance.reviewOf(booking) != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: AppButton(
                'JamNotes',
                height: 44,
                fontSize: 13,
                style: AppButtonStyle.tinted,
                onPressed: () => context.push(AppPaths.note(booking.noteKey)),
              ),
            ),
            if (studio != null && booking.status.isActive)
              Expanded(child: BestRouteButton(studio: studio)),
            if (studio != null && booking.status == BookingStatus.completed)
              Expanded(
                child: AppButton(
                  rated ? 'Change Rating' : 'Rate Studio',
                  height: 44,
                  fontSize: 13,
                  onPressed: () => showRatingSheet(context, booking),
                ),
              ),
          ],
        ),
        AppButton(
          'Complain About This Booking',
          height: 44,
          fontSize: 13,
          style: AppButtonStyle.surface,
          onPressed: () => showComplaintSheet(context, booking: booking),
        ),
      ],
    );
  }

  Widget _title() => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(booking.studioName, style: AppTypography.headlineSmall),
            Text(
              'Booking ID: #${booking.id}',
              style: AppTypography.geist(12, color: AppColors.textMuted),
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
  );

  Widget _payments() {
    final missed = booking.status == BookingStatus.expired;
    return SurfaceCard(
      radius: AppRadius.card,
      padding: const EdgeInsets.all(14),
      child: Column(
        spacing: 10,
        children: [
          ValueLine(
            !booking.status.isReleased && !missed
                ? 'Advance Paid Online'
                : booking.refunded
                ? 'Advance Refunded'
                : 'Advance Not Refunded',
            Format.taka(booking.advanceAmount),
            valueStyle: AppTypography.sora(13, weight: FontWeight.w600),
          ),
          if (!booking.status.isReleased && (!missed || booking.deskPaid))
            ValueLine(
              booking.deskPaid ? 'Paid at Studio' : 'To Pay at Studio',
              Format.taka(booking.dueAmount),
              valueStyle: AppTypography.sora(
                13,
                weight: FontWeight.w600,
                color: AppColors.secondary,
              ),
            ),
        ],
      ),
    );
  }
}

class _AccessCode extends StatelessWidget {
  const _AccessCode({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    radius: AppRadius.sm,
    color: AppColors.primaryTintSoft,
    border: AppColors.primary,
    padding: const EdgeInsets.all(12),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                'ACCESS CODE',
                style: AppTypography.geist(
                  10,
                  weight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              Text(booking.verificationCode, style: AppTypography.inter(18)),
            ],
          ),
        ),
        CircleIconButton(
          tooltip: 'Show ticket',
          radius: AppRadius.sm,
          color: AppColors.primary,
          icon: const AppIcon('qr_code', size: 18),
          onPressed: () => context.push(AppPaths.ticket(booking.id)),
        ),
      ],
    ),
  );
}

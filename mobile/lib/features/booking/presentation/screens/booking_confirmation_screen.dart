import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/booking.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/glow.dart';
import '../../../../widgets/motion.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/surface_card.dart';

class BookingConfirmationScreen extends StatelessWidget {
  const BookingConfirmationScreen({super.key, required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final muted = AppTypography.geist(13, color: AppColors.textSecondaryDark);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(AppPaths.home);
      },
      child: Scaffold(
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              child: ContentWidth(
                maxWidth: 480,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 32,
                    children: [
                      const Center(
                        child: PopIn(
                          duration: Duration(milliseconds: 700),
                          child: _SuccessMark(),
                        ),
                      ),
                      Reveal(
                        index: 2,
                        child: Column(
                          spacing: 8,
                          children: [
                            Text(
                              'Booking Confirmed!',
                              textAlign: TextAlign.center,
                              style: AppTypography.sora(
                                24,
                                weight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Booking ID: #${booking.id}',
                              style: AppTypography.geist(
                                14,
                                color: AppColors.textSecondaryDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Reveal(
                        index: 4,
                        child: SurfaceCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 12,
                            children: [
                              Text(
                                booking.studioName,
                                style: AppTypography.sora(16),
                              ),
                              Text(booking.roomAndSession, style: muted),
                              const CardLine(),
                              SizedBox(
                                width: double.infinity,
                                child: Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Date: ${Format.fullDate(booking.day)}',
                                      style: muted,
                                    ),
                                    Text(
                                      'Shift: ${booking.slot.shortRange}',
                                      style: muted,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Reveal(
                        index: 6,
                        child: _CodeBox(code: booking.verificationCode),
                      ),
                      Column(
                        spacing: 12,
                        children: [
                          AppButton(
                            'View Ticket & QR',
                            style: AppButtonStyle.surface,
                            onPressed: () =>
                                context.push(AppPaths.ticket(booking.id)),
                          ),
                          AppButton(
                            'Back to Home',
                            style: AppButtonStyle.quiet,
                            onPressed: () => context.go(AppPaths.home),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SuccessMark extends StatelessWidget {
  const _SuccessMark();

  @override
  Widget build(BuildContext context) => Glow(
    size: 100,
    glowSize: 120,
    color: AppColors.success.withValues(alpha: .2),
    blur: 15,
    child: Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.success.withAlpha(0x21),
        border: Border.all(color: AppColors.success, width: 3),
      ),
      child: const Center(
        child: AppIcon('check_circle', size: 32, color: AppColors.success),
      ),
    ),
  );
}

class _CodeBox extends StatelessWidget {
  const _CodeBox({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    radius: AppRadius.lg,
    color: AppColors.primaryTintSoft,
    border: AppColors.primary,
    borderWidth: 2,
    padding: const EdgeInsets.all(20),
    child: Column(
      spacing: 12,
      children: [
        Text(
          'AUTHORIZATION CODE',
          style: AppTypography.geist(
            12,
            weight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: SelectableText(code, style: AppTypography.inter(28)),
        ),
        Text(
          'Show this code at the studio desk to unlock your rehearsal room.',
          textAlign: TextAlign.center,
          style: AppTypography.geist(12, color: AppColors.textSecondaryDark),
        ),
      ],
    ),
  );
}

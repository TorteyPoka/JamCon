import 'package:flutter/material.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/router/navigation.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/booking.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/menu_rows.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/surface_card.dart';

class TicketScreen extends StatelessWidget {
  const TicketScreen({super.key, required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) => AppPage(
    maxWidth: 480,
    header: ScreenHeader(
      'Studio Ticket',
      onBack: () => context.popOr(AppPaths.booking(booking.id)),
    ),
    child: Column(
      spacing: 24,
      children: [
        _Stub(booking: booking),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: Text(
            'Please show this screen or QR code at the studio entrance. It '
            'will authorize your entry and sync with the automated gear box.',
            textAlign: TextAlign.center,
            style: AppTypography.geist(12, color: AppColors.textSecondaryDark),
          ),
        ),
      ],
    ),
  );
}

class _Stub extends StatelessWidget {
  const _Stub({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final studio = DatabaseService.instance.studioById(booking.studioId);
    final value = AppTypography.geist(13, weight: FontWeight.w600);
    return SurfaceCard(
      radius: AppRadius.pill,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Text(
                  booking.studioName,
                  style: AppTypography.sora(20, weight: FontWeight.w800),
                ),
                Text(
                  studio?.location ?? '',
                  style: AppTypography.geist(
                    13,
                    color: AppColors.textSecondaryDark,
                  ),
                ),
              ],
            ),
          ),
          const CardLine(dashed: true),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              spacing: 20,
              children: [
                const _QrTiles(),
                Column(
                  spacing: 6,
                  children: [
                    Text(
                      'AUTHORIZATION CODE',
                      style: AppTypography.geist(
                        11,
                        weight: FontWeight.w600,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        booking.verificationCode,
                        style: AppTypography.inter(
                          32,
                          weight: FontWeight.w900,
                          color: AppColors.secondary,
                        ),
                      ),
                    ),
                  ],
                ),
                Column(
                  spacing: 10,
                  children: [
                    ValueLine(
                      'Room Assigned',
                      booking.room == 'Room A'
                          ? 'Room A (Premium)'
                          : booking.room,
                      valueStyle: value,
                    ),
                    ValueLine(
                      'Date',
                      Format.fullDate(booking.day),
                      valueStyle: value,
                    ),
                    ValueLine(
                      'Session Timing',
                      booking.slot.range,
                      valueStyle: value,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const CardLine(dashed: true),
          Padding(
            padding: const EdgeInsets.all(16),
            child: AppButton(
              'Copy Code',
              height: 44,
              fontSize: 13,
              style: AppButtonStyle.tinted,
              onPressed: () => copyText(
                context,
                booking.verificationCode,
                'Authorization code copied',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The QR illustration of the design. It does not encode the code yet.
/// TODO: draw a real QR code once the studio app can scan one.
class _QrTiles extends StatelessWidget {
  const _QrTiles();

  static const _pattern = ['KPPK', 'PPKP', 'PKPP', 'KPPK'];

  @override
  Widget build(BuildContext context) => Container(
    width: 180,
    height: 180,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(AppRadius.md),
    ),
    child: Column(
      spacing: 4,
      children: [
        for (final row in _pattern)
          Row(
            spacing: 4,
            children: [
              for (final tile in row.split(''))
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: tile == 'K'
                        ? AppColors.backgroundDark
                        : AppColors.primary,
                    borderRadius: BorderRadius.circular(AppRadius.badge),
                  ),
                ),
            ],
          ),
      ],
    ),
  );
}

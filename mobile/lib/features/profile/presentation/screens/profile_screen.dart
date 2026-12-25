import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../models/app_user.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/database_service.dart';
import '../../../../services/preferences_service.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/menu_rows.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/surface_card.dart';
import '../widgets/account_sheets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const _help = [
    (
      'How do I get into the studio?',
      'Open the booking and show its access code or ticket at the desk.',
    ),
    (
      'When do I pay the rest?',
      'You pay 30% online to hold the shift and the rest at the studio.',
    ),
    (
      'How do I cancel?',
      'Open the booking from the Bookings tab and choose Cancel Booking.',
    ),
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      AuthService.instance,
      DatabaseService.instance,
    ]),
    builder: (context, _) {
      final user = AuthService.instance.currentUser;
      if (user == null) return const SizedBox.shrink();
      final menu = <(String, String, VoidCallback)>[
        ('user_cog', 'Edit Profile', () => showEditProfileSheet(context)),
        (
          'credit_card',
          'Payment Methods',
          () => showPaymentMethodsSheet(context),
        ),
        (
          'list_restart',
          'Booking History',
          () => context.go(AppPaths.pastBookings),
        ),
        (
          'bell_ring',
          'Notifications',
          () => showNotificationsSheet(
            context,
            title: 'Notifications',
            topics: const [
              PreferencesService.bookingUpdates,
              PreferencesService.sessionReminders,
            ],
          ),
        ),
        ('bell', 'My Complaints', () => context.go(AppPaths.complaints)),
        ('help_circle', 'Help & Support', () => showHelpSheet(context, _help)),
        (
          'info',
          'About JamCon',
          () => showInfoSheet(
            context,
            title: AppConstants.appName,
            subtitle: AppConstants.tagline,
            lines: const [('info', 'Version 1.0.0')],
          ),
        ),
      ];

      return AppPage(
        header: const ScreenHeader('My Profile'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 24,
          children: [
            Column(
              children: [
                EditableAvatar(
                  user: user,
                  boxSize: 80,
                  badgeSize: 26,
                  badgeIcon: 'pen_tool',
                ),
                const SizedBox(height: 14),
                Text(user.name, style: AppTypography.sora(18)),
                const SizedBox(height: 4),
                Text(
                  [
                    user.email,
                    if (user.phone.isNotEmpty) user.phone,
                  ].join(' · '),
                  textAlign: TextAlign.center,
                  style: AppTypography.geist(
                    13,
                    color: AppColors.textSecondaryDark,
                  ),
                ),
              ],
            ),
            _Stats(user: user),
            Column(
              spacing: 8,
              children: [
                for (final (icon, label, onTap) in menu)
                  MenuCard(icon: icon, label: label, onTap: onTap),
              ],
            ),
            AppButton(
              'Log Out',
              height: 44,
              fontSize: 13,
              style: AppButtonStyle.dangerText,
              onPressed: () => confirmLogOut(context),
            ),
          ],
        ),
      );
    },
  );
}

class _Stats extends StatelessWidget {
  const _Stats({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final stats = DatabaseService.instance.artistStats(user.id);
    return SurfaceCard(
      child: Row(
        children: [
          _stat('${stats.bookings}', 'Bookings', AppColors.primary),
          _divider,
          _stat('${stats.studios}', 'Studios', AppColors.secondary),
          _divider,
          _stat('${stats.hours}h', 'Jammed', Colors.white),
        ],
      ),
    );
  }

  static const _divider = SizedBox(
    width: 1,
    height: 36,
    child: ColoredBox(color: AppColors.border),
  );

  Widget _stat(String value, String label, Color color) => Expanded(
    child: Column(
      spacing: 4,
      children: [
        Text(value, style: AppTypography.sora(18, color: color)),
        Text(
          label,
          style: AppTypography.geist(11, color: AppColors.textSecondaryDark),
        ),
      ],
    ),
  );
}

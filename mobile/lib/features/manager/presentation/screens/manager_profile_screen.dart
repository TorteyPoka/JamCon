import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/revenue.dart';
import '../../../../models/studio.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/database_service.dart';
import '../../../../services/preferences_service.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/menu_rows.dart';
import '../../../../widgets/surface_card.dart';
import '../../../profile/presentation/widgets/account_sheets.dart';

class ManagerProfileScreen extends StatelessWidget {
  const ManagerProfileScreen({super.key});

  static const _help = [
    (
      'How do I check an artist in?',
      'Open the booking under Active Jams, verify the code and start the '
          'session.',
    ),
    (
      'How do I block a shift?',
      'Open Studio Settings, tap the shift until it says unavailable and save.',
    ),
    (
      'When is a request final?',
      'Once you accept it, the shift is reserved and the artist is confirmed.',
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
      final db = DatabaseService.instance;
      final studio = db.studioForOwner(user);
      final earnings = db.revenue(studio.id, RevenuePeriod.allTime).total;

      return AppPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              children: [
                EditableAvatar(
                  user: user,
                  boxSize: 84,
                  badgeSize: 24,
                  badgeIcon: 'edit',
                  badgeOutlined: false,
                ),
                const SizedBox(height: 12),
                Text(
                  user.name,
                  style: AppTypography.sora(18, weight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'Studio Manager · ${studio.name}',
                  style: AppTypography.geist(
                    12,
                    color: AppColors.textSecondaryDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _StudioRow(studio: studio),
            const SizedBox(height: 16),
            Row(
              spacing: 10,
              children: [
                _stat(
                  Format.takaShort(earnings),
                  'Total Earnings',
                  AppColors.primary,
                ),
                _stat(
                  '${db.totalBookings(studio.id)}',
                  'Total Bookings',
                  AppColors.secondary,
                ),
                _stat(
                  studio.rating > 0 ? '${studio.rating} ★' : '–',
                  'Avg Rating',
                  Colors.white,
                ),
              ],
            ),
            const SizedBox(height: 20),
            _Menu(
              items: [
                ('user', 'Edit Profile', () => showEditProfileSheet(context)),
                (
                  'music',
                  'Studio Settings',
                  () => context.push(AppPaths.shifts),
                ),
                (
                  'credit_card',
                  'Bank/Payment Details',
                  () => showPayoutAccountSheet(context),
                ),
                (
                  'bell',
                  'Notification Preferences',
                  () => showNotificationsSheet(
                    context,
                    title: 'Notification Preferences',
                    topics: const [
                      PreferencesService.newBookings,
                      'New requests',
                      'Cancellations',
                      'Payouts',
                    ],
                  ),
                ),
                (
                  'help_circle',
                  'Help & Support',
                  () => showHelpSheet(context, _help),
                ),
                (
                  'shield',
                  'Terms & Privacy',
                  () => showInfoSheet(
                    context,
                    title: 'Terms & Privacy',
                    lines: const [
                      (
                        'info',
                        'The terms of service and the privacy policy will be '
                            'published here before launch.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
            InkWell(
              onTap: () => confirmLogOut(context),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Log Out ${user.name}',
                  textAlign: TextAlign.center,
                  style: AppTypography.sora(14, color: AppColors.secondary),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  static Widget _stat(String value, String label, Color color) => Expanded(
    child: SurfaceCard(
      radius: AppRadius.sm,
      border: null,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(
            value,
            maxLines: 1,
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

class _StudioRow extends StatelessWidget {
  const _StudioRow({required this.studio});

  final Studio studio;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    radius: AppRadius.sm,
    padding: const EdgeInsets.all(12),
    onTap: () => context.go(AppPaths.manageStudio),
    child: Row(
      children: [
        Expanded(
          child: IconLine(icon: 'map_pin', gap: 10, text: studio.location),
        ),
        Text(
          'MANAGE',
          style: AppTypography.geist(
            12,
            weight: FontWeight.w600,
            color: AppColors.secondary,
          ),
        ),
      ],
    ),
  );
}

class _Menu extends StatelessWidget {
  const _Menu({required this.items});

  final List<(String icon, String label, VoidCallback onTap)> items;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surfaceDark,
    borderRadius: BorderRadius.circular(AppRadius.sm),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final (i, (icon, label, onTap)) in items.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 1),
            child: InkWell(
              onTap: onTap,
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        AppIcon(
                          icon,
                          size: 16,
                          color: AppColors.textSecondaryDark,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            label,
                            style: AppTypography.geist(
                              13,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const AppIcon(
                          'chevron_right',
                          size: 14,
                          color: AppColors.textSecondaryDark,
                        ),
                      ],
                    ),
                  ),
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: CardLine(),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

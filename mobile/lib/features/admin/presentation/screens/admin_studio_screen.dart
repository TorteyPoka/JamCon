import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/router/navigation.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/studio.dart';
import '../../../../models/studio_shift.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_image.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/app_sheet.dart';
import '../../../../widgets/fields_form.dart';
import '../../../../widgets/menu_rows.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/status_badge.dart';
import '../../../../widgets/studio_map.dart';
import '../../../../widgets/surface_card.dart';

/// Everything the manager entered, to decide whether the studio is real.
class AdminStudioScreen extends StatelessWidget {
  const AdminStudioScreen({super.key, required this.studio});

  final Studio studio;

  Future<void> _approve(BuildContext context) async {
    final sure = await confirmSheet(
      context,
      title: 'Approve ${studio.name}?',
      message: 'Artists can find and book it right away.',
      confirmLabel: 'Approve',
    );
    if (!sure || !context.mounted) return;
    await runAction(
      context,
      () => DatabaseService.instance.reviewStudio(studio, approve: true),
      done: 'Studio approved',
    );
  }

  Future<void> _reject(BuildContext context) async {
    var reason = '';
    final sure = await showAppSheet<bool>(
      context,
      title: 'Reject ${studio.name}?',
      subtitle:
          'Artists can no longer find it. Sessions that are already booked '
          'stay. The manager reads your reason and can ask again.',
      builder: (_) => FieldsForm(
        fields: const [('REASON', '', TextInputType.multiline)],
        validate: (values) => values[0].isEmpty
            ? 'Tell the manager what to change.'
            : values[0].length > 500
            ? 'Shorten it to 500 characters.'
            : null,
        saveLabel: 'Reject Studio',
        onSave: (values) => reason = values[0],
      ),
    );
    if (!(sure ?? false) || !context.mounted) return;
    await runAction(
      context,
      () => DatabaseService.instance.reviewStudio(
        studio,
        approve: false,
        note: reason,
      ),
      done: 'Studio rejected',
    );
  }

  Future<void> _findOnGoogle(BuildContext context) async {
    final opened = await launchUrl(
      Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': '${studio.name}, ${studio.place}',
      }),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      showMessage(context, 'Could not open Google Maps.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final (status, color) = switch (studio.approval) {
      StudioApproval.pending => ('WAITING', AppColors.warning),
      StudioApproval.approved => ('APPROVED', AppColors.success),
      StudioApproval.rejected => ('REJECTED', AppColors.danger),
    };
    return AppPage(
      header: ScreenHeader(
        studio.name,
        onBack: () => context.popOr(AppPaths.adminStudios),
        trailing: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: StatusBadge(status, color: color),
        ),
      ),
      bottomBar: BottomActionBar(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            spacing: 12,
            children: [
              if (studio.approval != StudioApproval.rejected)
                Expanded(
                  child: AppButton(
                    'Reject',
                    style: AppButtonStyle.dangerTinted,
                    onPressed: () => _reject(context),
                  ),
                ),
              if (!studio.approved)
                Expanded(
                  child: AppButton(
                    'Approve',
                    onPressed: () => _approve(context),
                  ),
                ),
            ],
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          if (studio.photos.isEmpty)
            _missing('No photos yet')
          else
            SizedBox(
              height: 120,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final photo in studio.photos)
                    Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: AppImage(photo, width: 160, height: 120),
                      ),
                    ),
                ],
              ),
            ),
          SurfaceCard(
            radius: AppRadius.card,
            padding: const EdgeInsets.all(14),
            child: Column(
              spacing: 12,
              children: [
                if (studio.dummy)
                  const IconLine(
                    icon: 'info',
                    text: 'Dummy studio for testing',
                  ),
                if (studio.ownerName.isNotEmpty)
                  IconLine(icon: 'user', text: studio.ownerName),
                IconLine(
                  icon: 'bell',
                  text: studio.phone.isEmpty ? 'No phone number' : studio.phone,
                ),
                IconLine(icon: 'map_pin', text: studio.place),
                IconLine(
                  icon: 'credit_card',
                  text: '${Format.taka(studio.ratePerShift)} for each shift',
                ),
                IconLine(
                  icon: 'alarm_clock',
                  text: [
                    for (final key in studio.shifts)
                      StudioShift.fromKey(key).shortRange,
                  ].join(', '),
                ),
                if (studio.reviewNote.isNotEmpty)
                  IconLine(
                    icon: 'x_circle',
                    text: 'Your reason: ${studio.reviewNote}',
                  ),
              ],
            ),
          ),
          if (studio.pinned)
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: SizedBox(height: 180, child: PinnedMap(studio: studio)),
            )
          else
            _missing('The manager has not put a pin on the map yet'),
          AppButton(
            'Find on Google Maps',
            height: 44,
            fontSize: 13,
            style: AppButtonStyle.surface,
            onPressed: () => _findOnGoogle(context),
          ),
          _text('Description', studio.description),
          _text('Facilities & Gear', studio.facilityLabels.join(', ')),
        ],
      ),
    );
  }

  static Widget _missing(String text) => IconLine(icon: 'info', text: text);

  static Widget _text(String title, String text) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 6,
    children: [
      Text(title, style: AppTypography.sora(14)),
      Text(
        text.isEmpty ? 'Not filled in' : text,
        style: AppTypography.geist(
          13,
          height: 1.5,
          color: AppColors.textSecondaryDark,
        ),
      ),
    ],
  );
}

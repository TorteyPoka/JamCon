import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/photo_picker.dart';
import '../../../../models/studio.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/app_image.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/app_sheet.dart';
import '../../../../widgets/app_toggle.dart';
import '../../../../widgets/status_badge.dart';
import '../../../../widgets/studio_map.dart';
import '../../../../widgets/surface_card.dart';
import '../../../../widgets/fields_form.dart';

class StudioManagementScreen extends StatelessWidget {
  const StudioManagementScreen({super.key});

  Future<void> _edit(
    BuildContext context, {
    required String title,
    required List<(String, String, TextInputType)> fields,
    required String? Function(List<String>) validate,
    required ValueChanged<List<String>> apply,
    required Studio studio,
  }) async {
    final saved = await showAppSheet<bool>(
      context,
      title: title,
      builder: (_) => FieldsForm(
        fields: fields,
        validate: validate,
        onSave: (values) {
          apply(values);
          DatabaseService.instance.updateStudio(studio);
        },
      ),
    );
    if ((saved ?? false) && context.mounted) {
      showMessage(context, 'Studio updated');
    }
  }

  void _editProfile(BuildContext context, Studio studio) => _edit(
    context,
    title: 'Edit Studio Profile',
    studio: studio,
    fields: [
      ('STUDIO NAME', studio.name, TextInputType.text),
      ('PHONE', studio.phone, TextInputType.phone),
      ('DESCRIPTION', studio.description, TextInputType.multiline),
    ],
    validate: (values) => values[0].isEmpty ? 'Enter the studio name.' : null,
    apply: (values) {
      studio
        ..name = values[0]
        ..phone = values[1]
        ..description = values[2];
    },
  );

  void _editLocation(BuildContext context, Studio studio) => _edit(
    context,
    title: 'Edit Location',
    studio: studio,
    fields: [
      ('AREA, CITY', studio.location, TextInputType.text),
      ('FULL ADDRESS', studio.address, TextInputType.streetAddress),
      ('LANDMARK', studio.landmark, TextInputType.text),
    ],
    validate: (values) => values[0].isEmpty ? 'Enter the area and city.' : null,
    apply: (values) {
      studio
        ..location = values[0]
        ..address = values[1]
        ..landmark = values[2];
    },
  );

  void _editPrice(BuildContext context, Studio studio) => _edit(
    context,
    title: 'Change Price',
    studio: studio,
    fields: [
      ('PRICE PER HOUR (৳)', '${studio.ratePerHour}', TextInputType.number),
    ],
    validate: (values) => (int.tryParse(values[0]) ?? 0) <= 0
        ? 'Enter a price in whole taka.'
        : null,
    apply: (values) => studio.ratePerHour = int.parse(values[0]),
  );

  Future<void> _addPhoto(Studio studio) async {
    final photo = await pickPhoto();
    if (photo == null) return;
    await DatabaseService.instance.addStudioPhoto(studio, photo);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: DatabaseService.instance,
    builder: (context, _) {
      final user = AuthService.instance.currentUser;
      if (user == null) return const SizedBox.shrink();
      final studio = DatabaseService.instance.studioForOwner(user);
      return AppPage(
        behindStatusBar: true,
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            _Cover(studio: studio),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 20,
                children: [
                  if (studio.approval == StudioApproval.rejected)
                    _Rejected(studio: studio),
                  _Heading(
                    studio: studio,
                    onEdit: () => _editProfile(context, studio),
                  ),
                  const CardLine(),
                  _Photos(studio: studio, onAdd: () => _addPhoto(studio)),
                  const CardLine(),
                  Text('Edit Location', style: AppTypography.sora(14)),
                  _MapLocation(
                    studio: studio,
                    onEdit: () => _editLocation(context, studio),
                  ),
                  _PriceAndDescription(
                    studio: studio,
                    onChangePrice: () => _editPrice(context, studio),
                  ),
                  if (studio.facilities.isNotEmpty) ...[
                    const CardLine(),
                    _Facilities(studio: studio),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Why JamCon turned the studio down, and the way to ask again.
class _Rejected extends StatelessWidget {
  const _Rejected({required this.studio});

  final Studio studio;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    border: AppColors.danger,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Text(
          'JamCon did not approve this studio',
          style: AppTypography.sora(14),
        ),
        if (studio.reviewNote.isNotEmpty)
          Text(studio.reviewNote, style: AppTypography.geist(13, height: 1.4)),
        AppButton(
          'Ask Again',
          height: 42,
          onPressed: () => runAction(
            context,
            () => DatabaseService.instance.resubmitStudio(studio),
            done: 'Sent. JamCon checks your studio again.',
          ),
        ),
      ],
    ),
  );
}

/// The pin that artists see on the map.
class _MapLocation extends StatelessWidget {
  const _MapLocation({required this.studio, required this.onEdit});

  final Studio studio;

  /// Changes the written address.
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 10,
    children: [
      MapPreview(
        studio: studio,
        label: 'Set the location',
        onTap: () => context.push(AppPaths.pinLocation),
      ),
      Row(
        spacing: 10,
        children: [
          Expanded(
            child: AppButton(
              'Edit Address',
              height: 42,
              fontSize: 13,
              style: AppButtonStyle.surface,
              onPressed: onEdit,
            ),
          ),
          Expanded(
            child: AppButton(
              studio.pinned ? 'Move the Pin' : 'Set the Pin',
              height: 42,
              fontSize: 13,
              style: AppButtonStyle.surface,
              icon: const AppIcon(
                'map_pin',
                size: 16,
                color: AppColors.primary,
              ),
              onPressed: () => context.push(AppPaths.pinLocation),
            ),
          ),
        ],
      ),
    ],
  );
}

class _Cover extends StatelessWidget {
  const _Cover({required this.studio});

  final Studio studio;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final (label, color) = studio.approval == StudioApproval.rejected
        ? ('● NOT APPROVED', AppColors.danger)
        : !studio.approved
        ? ('● WAITING FOR APPROVAL', AppColors.secondary)
        : studio.online
        ? ('● ONLINE', AppColors.success)
        : ('● OFFLINE', AppColors.textSecondaryDark);
    return SizedBox(
      height: 160 + top,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/studio_cover.jpg', fit: BoxFit.cover),
          Positioned(
            left: 12,
            top: 12 + top,
            child: Semantics(
              toggled: studio.online,
              label: 'Visible to artists',
              child: GestureDetector(
                onTap: () {
                  if (!studio.approved) {
                    return showMessage(
                      context,
                      'JamCon checks new studios before artists see them.',
                    );
                  }
                  studio.online = !studio.online;
                  DatabaseService.instance.updateStudio(studio);
                  showMessage(
                    context,
                    studio.online
                        ? 'Artists can find your studio'
                        : 'Your studio is hidden from artists',
                  );
                },
                child: StatusBadge(
                  label,
                  color: color,
                  fill: AppColors.scrim,
                  fontSize: 11,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.studio, required this.onEdit});

  final Studio studio;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              studio.name,
              style: AppTypography.sora(20, weight: FontWeight.w800),
            ),
          ),
          if (studio.rating > 0) ...[
            const AppIcon('star', size: 14, color: AppColors.warning),
            const SizedBox(width: 4),
            Text(
              '${studio.rating}',
              style: AppTypography.geist(12, weight: FontWeight.w700),
            ),
          ],
        ],
      ),
      const SizedBox(height: 6),
      Text(
        studio.location,
        style: AppTypography.geist(13, color: AppColors.textSecondaryDark),
      ),
      const SizedBox(height: 6),
      SurfaceCard(
        radius: AppRadius.xs,
        padding: const EdgeInsets.symmetric(vertical: 8),
        onTap: onEdit,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            const AppIcon('edit', size: 14),
            Text(
              'Edit Studio Profile',
              style: AppTypography.geist(13, weight: FontWeight.w600),
            ),
          ],
        ),
      ),
    ],
  );
}

class _Photos extends StatelessWidget {
  const _Photos({required this.studio, required this.onAdd});

  final Studio studio;
  final VoidCallback onAdd;

  void _open(BuildContext context, ImageProvider photo, VoidCallback? remove) {
    showAppSheet<void>(
      context,
      title: 'Studio Photo',
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Image(image: photo, height: 260, fit: BoxFit.cover),
          ),
          if (remove != null)
            AppButton(
              'Remove Photo',
              style: AppButtonStyle.dangerTinted,
              onPressed: () {
                Navigator.pop(sheet);
                remove();
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 10,
    children: [
      Text('Studio Photos', style: AppTypography.sora(14)),
      SizedBox(
        height: 70,
        child: ListView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          children: [
            Semantics(
              button: true,
              label: 'Add a photo',
              child: DashedBorder(
                radius: AppRadius.sm,
                child: SurfaceCard(
                  border: null,
                  radius: AppRadius.sm,
                  padding: EdgeInsets.zero,
                  onTap: onAdd,
                  child: const SizedBox.square(
                    dimension: 70,
                    child: Center(
                      child: AppIcon(
                        'plus',
                        size: 18,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            for (final path in studio.photos)
              _tile(
                context,
                imageFor(path),
                isWebImage(path)
                    ? () => DatabaseService.instance.removeStudioPhoto(
                        studio,
                        path,
                      )
                    : null,
              ),
            for (final bytes in studio.addedPhotos)
              _tile(context, MemoryImage(bytes), () {
                studio.addedPhotos.remove(bytes);
                DatabaseService.instance.updateStudio(studio);
              }),
          ],
        ),
      ),
    ],
  );

  Widget _tile(
    BuildContext context,
    ImageProvider photo,
    VoidCallback? remove,
  ) => Padding(
    padding: const EdgeInsets.only(left: 10),
    child: GestureDetector(
      onTap: () => _open(context, photo, remove),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Image(image: photo, width: 70, height: 70, fit: BoxFit.cover),
      ),
    ),
  );
}

class _PriceAndDescription extends StatelessWidget {
  const _PriceAndDescription({
    required this.studio,
    required this.onChangePrice,
  });

  final Studio studio;
  final VoidCallback onChangePrice;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  'Default Pricing',
                  style: AppTypography.geist(
                    12,
                    color: AppColors.textSecondaryDark,
                  ),
                ),
                Text(
                  '${Format.taka(studio.ratePerHour)}/hr',
                  style: AppTypography.sora(
                    18,
                    weight: FontWeight.w800,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
          SurfaceCard(
            radius: AppRadius.xs,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            onTap: onChangePrice,
            child: Text(
              'Change Price',
              style: AppTypography.geist(12, weight: FontWeight.w600),
            ),
          ),
        ],
      ),
      if (studio.description.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text('Description', style: AppTypography.sora(14)),
        const SizedBox(height: 6),
        Text(
          studio.description,
          style: AppTypography.geist(
            12,
            height: 1.5,
            color: AppColors.textSecondaryDark,
          ),
        ),
      ],
    ],
  );
}

class _Facilities extends StatelessWidget {
  const _Facilities({required this.studio});

  final Studio studio;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Facilities & Gear', style: AppTypography.sora(14)),
      const SizedBox(height: 12),
      for (final (i, entry) in studio.facilities.entries.indexed)
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  entry.key,
                  style: AppTypography.geist(
                    13,
                    color: entry.value
                        ? Colors.white
                        : AppColors.textSecondaryDark,
                  ),
                ),
              ),
              AppToggle(
                label: entry.key,
                value: entry.value,
                onChanged: (value) {
                  studio.facilities[entry.key] = value;
                  DatabaseService.instance.updateStudio(studio);
                },
              ),
            ],
          ),
        ),
    ],
  );
}

import 'package:flutter/material.dart';

import "../../../../widgets/fields_form.dart";

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/photo_picker.dart';
import '../../../../models/app_user.dart';
import '../../../../services/appearance_service.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/preferences_service.dart';
import '../../../../widgets/expandable.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_sheet.dart';
import '../../../../widgets/app_toggle.dart';
import '../../../../widgets/user_avatar.dart';

/// The sheets behind the profile menus of artists and managers.

Future<void> showEditProfileSheet(BuildContext context) async {
  final user = AuthService.instance.currentUser;
  if (user == null) return;
  var confirming = Future.value(false);
  final saved = await showAppSheet<bool>(
    context,
    title: 'Edit Profile',
    builder: (context) => FieldsForm(
      fields: [
        ('FULL NAME', user.name, TextInputType.name),
        ('EMAIL ADDRESS', user.email, TextInputType.emailAddress),
        ('PHONE', user.phone, TextInputType.phone),
      ],
      validate: (values) => values[0].isEmpty
          ? 'Enter your name.'
          : !values[1].contains('@')
          ? 'Enter a valid email address.'
          : null,
      onSave: (values) => confirming = AuthService.instance.updateProfile(
        name: values[0],
        email: values[1],
        phone: values[2],
      ),
      footer: AppButton(
        'Delete Account',
        height: 44,
        fontSize: 13,
        style: AppButtonStyle.dangerText,
        onPressed: () => Navigator.pop(context, false),
      ),
    ),
  );
  if (saved == null || !context.mounted) return;
  if (!saved) return _deleteAccount(context);
  showMessage(context, 'Profile updated');
  if (await confirming && context.mounted) {
    showMessage(context, 'Confirm the new address from your inbox.');
  }
}

Future<void> _deleteAccount(BuildContext context) async {
  final confirmed = await confirmSheet(
    context,
    title: 'Delete Account?',
    message:
        'Your profile, notes and bookmarks are removed for good. Payment '
        'records are kept without your name.',
    cancelLabel: 'Keep Account',
    confirmLabel: 'Delete Account',
    danger: true,
  );
  if (!confirmed || !context.mounted) return;
  await runAction(context, AuthService.instance.deleteAccount);
}

Future<void> changeProfilePhoto(BuildContext context) async {
  final photo = await pickPhoto();
  if (photo != null) AuthService.instance.updateProfile(photo: photo);
}

Future<void> showPaymentMethodsSheet(BuildContext context) => showInfoSheet(
  context,
  title: 'Payment Methods',
  subtitle: 'The advance for a booking is paid with bKash.',
  lines: const [('credit_card', 'bKash')],
);

Future<void> showPayoutAccountSheet(BuildContext context) async {
  final prefs = PreferencesService.instance;
  final saved = await showAppSheet<bool>(
    context,
    title: 'Bank/Payment Details',
    subtitle: 'Where your payouts are sent.',
    builder: (_) => FieldsForm(
      fields: [
        ('ACCOUNT HOLDER', prefs.payoutName, TextInputType.name),
        ('ACCOUNT NUMBER', prefs.payoutNumber, TextInputType.number),
      ],
      validate: (values) =>
          values.any((v) => v.isEmpty) ? 'Fill in both fields.' : null,
      onSave: (values) =>
          prefs.savePayoutAccount(name: values[0], number: values[1]),
    ),
  );
  if ((saved ?? false) && context.mounted) {
    showMessage(context, 'Payment details saved');
  }
}

Future<void> showNotificationsSheet(
  BuildContext context, {
  required String title,
  required List<String> topics,
}) => showAppSheet<void>(
  context,
  title: title,
  builder: (_) => ListenableBuilder(
    listenable: PreferencesService.instance,
    builder: (context, _) => Column(
      spacing: 16,
      children: [
        for (final topic in topics)
          Row(
            children: [
              Expanded(child: Text(topic, style: AppTypography.geist(14))),
              AppToggle(
                label: topic,
                value: PreferencesService.instance.notifies(topic),
                onChanged: (value) =>
                    PreferencesService.instance.setNotifies(topic, value),
              ),
            ],
          ),
      ],
    ),
  ),
);

Future<void> showHelpSheet(
  BuildContext context,
  List<(String question, String answer)> entries,
) => showAppSheet<void>(
  context,
  title: 'Help & Support',
  builder: (_) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      for (final (i, (question, answer)) in entries.indexed)
        ExpandableCard(
          title: question,
          open: i == 0,
          body: Text(
            answer,
            style: AppTypography.geist(
              12,
              height: 1.5,
              color: AppColors.textMuted,
            ),
          ),
        ),
    ],
  ),
);

Future<void> confirmLogOut(BuildContext context) async {
  final confirmed = await confirmSheet(
    context,
    title: 'Log Out?',
    message: 'You need to sign in again to see your bookings.',
    confirmLabel: 'Log Out',
    danger: true,
  );
  // The router returns to the login screen.
  if (confirmed) await AuthService.instance.signOut();
}

/// A profile photo with an edit badge in its corner.
class EditableAvatar extends StatelessWidget {
  const EditableAvatar({
    super.key,
    required this.user,
    required this.boxSize,
    required this.badgeSize,
    required this.badgeIcon,
    this.badgeOutlined = true,
  });

  final AppUser user;
  final double boxSize;
  final double badgeSize;
  final String badgeIcon;
  final bool badgeOutlined;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Change photo',
    child: GestureDetector(
      onTap: () => changeProfilePhoto(context),
      child: SizedBox.square(
        dimension: boxSize,
        child: Stack(
          children: [
            Center(child: UserAvatar.of(user, size: 80)),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: badgeSize,
                height: badgeSize,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: badgeOutlined
                      ? Border.all(color: AppColors.background, width: 2)
                      : null,
                ),
                child: Center(
                  child: AppIcon(badgeIcon, size: 12, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Dark, light, or as the phone is set.
Future<void> showAppearanceSheet(BuildContext context) async {
  final appearance = AppearanceService.instance;
  final picked = await pickOptionSheet(
    context,
    title: 'Appearance',
    selected: appearance.value,
    options: [
      for (final MapEntry(:key, :value) in AppearanceService.labels.entries)
        (key, value),
    ],
  );
  if (picked != null) await appearance.choose(picked);
}

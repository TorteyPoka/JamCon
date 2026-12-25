import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/backend/backend.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_sheet.dart';
import '../../../../widgets/app_text_field.dart';

/// Asks for a new password after a reset link was opened.
Future<void> showNewPasswordSheet(BuildContext context) async {
  final saved = await showAppSheet<bool>(
    context,
    title: 'Set a New Password',
    builder: (_) => const _NewPasswordForm(),
  );
  if ((saved ?? false) && context.mounted) {
    showMessage(context, 'Password changed');
  }
}

class _NewPasswordForm extends StatefulWidget {
  const _NewPasswordForm();

  @override
  State<_NewPasswordForm> createState() => _NewPasswordFormState();
}

class _NewPasswordFormState extends State<_NewPasswordForm> {
  final _password = TextEditingController();
  bool _saving = false;
  String? _problem;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_password.text.length < 8) {
      return setState(() => _problem = 'Use at least 8 characters.');
    }
    setState(() => _saving = true);
    try {
      await AuthService.instance.setPassword(_password.text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Setting the password failed: $e');
      if (mounted) setState(() => _problem = describeError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 20,
    children: [
      AppTextField(
        label: 'NEW PASSWORD',
        controller: _password,
        compact: true,
        obscure: true,
        autofillHints: const [AutofillHints.newPassword],
        onSubmitted: (_) => _save(),
      ),
      if (_problem != null)
        Text(
          _problem!,
          style: AppTypography.geist(12, color: AppColors.danger),
        ),
      AppButton('Save Password', loading: _saving, onPressed: _save),
    ],
  );
}

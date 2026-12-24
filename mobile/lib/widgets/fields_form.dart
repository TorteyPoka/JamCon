import 'package:flutter/material.dart';

import '../app/theme/app_typography.dart';
import '../app/theme/app_colors.dart';
import 'app_button.dart';
import 'app_text_field.dart';

/// A sheet's edit form. Pops true once saved.
class FieldsForm extends StatefulWidget {
  const FieldsForm({
    super.key,
    required this.fields,
    required this.validate,
    required this.onSave,
    this.saveLabel = 'Save Changes',
    this.footer,
  });

  /// Label, current value and keyboard of each field.
  final List<(String label, String value, TextInputType keyboard)> fields;

  /// Returns what is wrong with the trimmed values, or null.
  final String? Function(List<String> values) validate;
  final ValueChanged<List<String>> onSave;
  final String saveLabel;

  /// Shown under the save button.
  final Widget? footer;

  @override
  State<FieldsForm> createState() => _FieldsFormState();
}

class _FieldsFormState extends State<FieldsForm> {
  late final _controllers = [
    for (final (_, value, _) in widget.fields)
      TextEditingController(text: value),
  ];
  String? _problem;

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    final values = [for (final c in _controllers) c.text.trim()];
    final problem = widget.validate(values);
    if (problem != null) return setState(() => _problem = problem);
    widget.onSave(values);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: [
      for (final (i, (label, _, keyboard)) in widget.fields.indexed)
        AppTextField(
          label: label,
          compact: true,
          controller: _controllers[i],
          keyboardType: keyboard,
          maxLines: keyboard == TextInputType.multiline ? 6 : 1,
        ),
      if (_problem != null)
        Text(
          _problem!,
          style: AppTypography.geist(12, color: AppColors.danger),
        ),
      AppButton(widget.saveLabel, onPressed: _save),
      ?widget.footer,
    ],
  );
}

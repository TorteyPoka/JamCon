import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_radius.dart';
import '../app/theme/app_typography.dart';

/// A labelled input. [compact] is the smaller size of the card form.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.label,
    this.labelTrailing,
    required this.controller,
    this.hint,
    this.suffix,
    this.prefix,
    this.compact = false,
    this.obscure = false,
    this.maxLines = 1,
    this.keyboardType,
    this.inputFormatters,
    this.autofillHints,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.onTap,
    this.focusNode,
    this.textStyle,
    this.height,
    this.horizontalPadding,
  });

  final String? label;
  final Widget? labelTrailing;
  final TextEditingController controller;
  final String? hint;
  final Widget? suffix;
  final Widget? prefix;
  final bool compact;
  final bool obscure;
  final int maxLines;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final FocusNode? focusNode;
  final TextStyle? textStyle;
  final double? height;
  final double? horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final style = textStyle ?? AppTypography.geist(14);
    final field = Semantics(
      label: label,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        obscureText: obscure,
        obscuringCharacter: '•',
        maxLines: maxLines,
        minLines: maxLines == 1 ? null : 3,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        autofillHints: autofillHints,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        onChanged: onChanged,
        onTap: onTap,
        cursorWidth: 1.5,
        style: obscure
            ? style.copyWith(color: AppColors.textSecondaryDark)
            : style,
        decoration: InputDecoration.collapsed(
          hintText: hint,
          hintStyle: style.copyWith(color: AppColors.textSecondaryDark),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label!,
                style: AppTypography.geist(
                  compact ? 11 : 12,
                  weight: FontWeight.w600,
                  color: AppColors.textSecondaryDark,
                ),
              ),
              ?labelTrailing,
            ],
          ),
          SizedBox(height: compact ? 6 : 8),
        ],
        Container(
          height: maxLines == 1 ? height ?? (compact ? 44 : 48) : null,
          alignment: maxLines == 1 ? Alignment.centerLeft : null,
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding ?? (compact ? 12 : 16),
            vertical: maxLines == 1 ? 0 : 14,
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(color: AppColors.border),
          ),
          decoration: BoxDecoration(
            color: compact ? AppColors.backgroundDark : AppColors.surfaceDark,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Row(
            children: [
              if (prefix != null) ...[prefix!, const SizedBox(width: 10)],
              Expanded(child: field),
              ?suffix,
            ],
          ),
        ),
      ],
    );
  }
}

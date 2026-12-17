import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/password_visibility_toggle.dart';

/// Auth form field: bold readable label above, rounded field with
/// brand-orange focus border and crisp error message below.
class BuildInput extends StatefulWidget {
  const BuildInput({
    super.key,
    required this.label,
    required this.controller,
    this.obscureText = false,
    this.isPassword = false,
    this.keyboardType,
    this.suffixIcon,
    this.errorText,
    this.onChanged,
    this.readOnly = false,
    this.onTap,
    this.hint,
  });

  final String label;
  final TextEditingController controller;
  final bool obscureText;

  /// Password field: text starts obscured and the shared eye toggle
  /// (show/hide) is embedded automatically — every password field in
  /// the app gets it by setting this, no hand-rolled suffix needed.
  final bool isPassword;
  final TextInputType? keyboardType;
  final Widget? suffixIcon;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final bool readOnly;
  final VoidCallback? onTap;
  final String? hint;

  @override
  State<BuildInput> createState() => _BuildInputState();
}

class _BuildInputState extends State<BuildInput> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    final controller = widget.controller;
    final errorText = widget.errorText;
    final hasError = errorText != null;
    OutlineInputBorder border(Color color, [double width = 1.2]) =>
        OutlineInputBorder(
          borderRadius: AppRadius.borderLg,
          borderSide: BorderSide(color: color, width: width),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: controller,
          obscureText: widget.isPassword ? _obscured : widget.obscureText,
          keyboardType: widget.isPassword
              ? TextInputType.visiblePassword
              : widget.keyboardType,
          onChanged: widget.onChanged,
          readOnly: widget.readOnly,
          onTap: widget.onTap,
          style: context.textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: widget.hint,
            suffixIcon: widget.isPassword
                ? PasswordVisibilityToggle(
                    obscured: _obscured,
                    onToggle: () => setState(() => _obscured = !_obscured),
                  )
                : widget.suffixIcon,
            filled: true,
            fillColor: context.colors.surface,
            contentPadding: AppSpacing.fieldContentPadding,
            enabledBorder: border(
              hasError ? AppColors.error : context.colors.outline,
            ),
            focusedBorder: border(
              hasError ? AppColors.error : AppColors.primary,
              1.6,
            ),
            errorBorder: border(AppColors.error),
            focusedErrorBorder: border(AppColors.error, 1.6),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            errorText,
            style: context.textTheme.bodySmall?.copyWith(
              color: AppColors.error,
            ),
          ),
        ],
      ],
    );
  }
}

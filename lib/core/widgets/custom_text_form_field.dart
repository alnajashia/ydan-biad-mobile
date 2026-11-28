import 'package:dahah/core/constants/app_constants.dart';
import 'package:dahah/core/widgets/custom_input_decoration.dart';
import 'package:flutter/material.dart';

class CustomTextFormField extends StatelessWidget {
  const CustomTextFormField({
    super.key,
    this.focus,
    required this.keyboardType,
    required this.inputController,
    required this.theme,
    required this.validation,
    required this.labelText,
    required this.hintText,
    required this.icon,
    this.alighnment = TextDirection.rtl,
    this.disabled = false,
    this.horizontalPadding = AppConstants.horizontalFieldPadding,
    this.verticalPadding = AppConstants.verticallFieldPadding,
    this.fontSize = 16,
    this.iconSize = 24,
    this.iconColor
  });
  final FocusNode? focus;
  final TextInputType keyboardType;
  final TextEditingController inputController;
  final String? Function(String?)? validation;
  final ThemeData theme;
  final String labelText;
  final String hintText;
  final IconData icon;
  final TextDirection alighnment;
  final bool disabled;
  final double verticalPadding;
  final double horizontalPadding;
  final double fontSize;
  final double iconSize;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      enabled: !disabled,
      focusNode: focus,
      keyboardType: keyboardType,
      controller: inputController,
      textDirection: alighnment,
      style: theme.textTheme.bodyLarge?.copyWith(
        color: theme.colorScheme.onSurface,
      ),
      decoration: inputDecoration(
        iconColor: iconColor,
        iconSize: iconSize,
        fontSize: fontSize,
        context,
        label: labelText,
        hint: hintText,
        icon: icon,
        horizontalPadding: horizontalPadding,
        verticalPadding: verticalPadding,
      ),
      validator: validation,
    );
  }
}

import 'package:flutter/material.dart';

import '../../../../core/widgets/app_button.dart';

/// Ahmed's primary form button — now the app's shared [AppButton]
/// (brand color, phone-sized height, loading state).
class FormButton extends StatelessWidget {
  const FormButton({
    super.key,
    required this.buttonName,
    required this.functionName,
    this.isLoading = false,
    this.height = 52,
  });

  final String buttonName;

  /// Null = grey disabled (form not filled/changed yet).
  final VoidCallback? functionName;
  final bool isLoading;
  final double height;

  @override
  Widget build(BuildContext context) => AppButton(
    label: buttonName,
    onPressed: functionName,
    isLoading: isLoading,
    height: height,
  );
}

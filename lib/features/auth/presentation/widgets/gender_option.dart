// lib/features/auth/presentation/widgets/gender_option.dart
import 'package:flutter/material.dart';
import 'package:mjr_prjct/core/theme/app_colors.dart';

class GenderOption extends StatelessWidget {
  const GenderOption({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(
            value: isSelected,
            activeColor: AppColors.primary,
            onChanged: (_) => onTap(),
          ),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 15)),
        ],
      ),
    );
  }
}

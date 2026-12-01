import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// One gender choice (radio-style checkbox + label), in the
/// brand color when selected.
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
      borderRadius: BorderRadius.circular(8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(
            value: isSelected,
            activeColor: AppColors.primary,
            onChanged: (_) => onTap(),
          ),
          const SizedBox(width: 6),
          Text(label, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}

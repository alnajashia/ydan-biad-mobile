import 'package:flutter/material.dart';
import 'package:mjr_prjct/core/theme/app_colors.dart';

class ShipmentStatus extends StatelessWidget {
  final String status;
  const ShipmentStatus({super.key, required this.status});

  Widget statusBadge(String status) {
    Color backgroundColor;
    Color textColor;

    switch (status) {
      case 'في الطريق':
        backgroundColor = const Color(0xFFE6F7E6);
        textColor = AppColors.success;
        break;

      case 'قيد الانتظار':
        backgroundColor = const Color(0xFFFFF3E0);
        textColor = const Color(0xFFE68A00);
        break;

      case 'مرفوض':
        backgroundColor = const Color(0xFFFFE6E6);
        textColor = AppColors.error;
        break;

      default:
        backgroundColor = Colors.grey.shade200;
        textColor = Colors.grey.shade700;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(status, style: TextStyle(color: textColor, fontSize: 12)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return statusBadge(status);
  }
}

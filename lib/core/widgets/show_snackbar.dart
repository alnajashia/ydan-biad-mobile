import 'package:flutter/material.dart';

void showSnackBar({
  required BuildContext context,
  required String message,
  Color? backgroundColor,
  Image? image,
  Icon? icon,
}) {
  final colorScheme = Theme.of(context).colorScheme;

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      elevation: 0,

      content: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),

          decoration: BoxDecoration(
            color: backgroundColor ?? colorScheme.primary,
            borderRadius: BorderRadius.circular(16),
          ),

          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[icon, const SizedBox(width: 12)],
              if (image != null) ...[image, const SizedBox(width: 12)],

              Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),

      duration: const Duration(seconds: 3),
    ),
  );
}

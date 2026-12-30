import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../extensions/context_extensions.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// One labelled code with a copy icon (Ahmed, 2026-12-30):
/// tapping the icon copies only the code and confirms with
/// «تم نسخ الرمز»; it never triggers the surrounding card.
class CopyableCodeRow extends StatelessWidget {
  const CopyableCodeRow({super.key, required this.label, required this.code});

  final String label;
  final String code;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.secondaryTint(theme.brightness),
        borderRadius: AppRadius.borderMd,
        border: Border.all(color: theme.dividerColor),
      ),
      child: Row(
        children: [
          const Icon(Icons.key_outlined, size: 18, color: AppColors.secondary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                '$label: $code',
                style: theme.textTheme.titleSmall,
                textDirection: TextDirection.rtl,
                maxLines: 1,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.copy_outlined, size: 20),
            color: AppColors.secondary,
            tooltip: context.l10n.copyCode,
            visualDensity: VisualDensity.compact,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: code));
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(content: Text(context.l10n.codeCopied)),
                  );
              }
            },
          ),
        ],
      ),
    );
  }
}

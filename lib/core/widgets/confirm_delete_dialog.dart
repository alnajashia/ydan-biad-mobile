import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';

/// Permanent-deletion confirmation (Ahmed's system-wide rule):
/// pressing delete shows this popup first; only confirming
/// deletes, and «إلغاء» does nothing. Same dialog pattern as
/// the shipment delete confirmation in shipment tracking.
Future<bool> showConfirmDeleteDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(dialogContext.l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(dialogContext).colorScheme.error,
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed == true;
}

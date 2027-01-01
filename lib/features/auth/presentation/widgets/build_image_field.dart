import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/confirm_delete_dialog.dart';

/// Professional identity-photo upload card: dashed-border drop zone
/// with a tinted icon, label and hint while empty; once a photo is
/// picked it shows a thumbnail preview, the file name, a «تغيير»
/// (change) action and a remove (✕) button. Flat brand colours only.
class BuildImageField extends StatelessWidget {
  const BuildImageField({
    super.key,
    required this.label,
    required this.fileName,
    required this.onTap,
    this.file,
    this.onRemove,
    this.errorText,
  });

  final String label;
  final String? fileName;

  /// The picked image, shown as a preview thumbnail when present.
  final File? file;
  final VoidCallback onTap;

  /// Clears the picked photo; the ✕ button shows only when set.
  final VoidCallback? onRemove;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasError = errorText != null;
    final hasFile = fileName != null;
    final borderColor = hasError
        ? AppColors.error
        : hasFile
        ? AppColors.primary
        : context.colors.outline;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        CustomPaint(
          painter: _DashedBorderPainter(
            color: borderColor,
            radius: AppRadius.lg,
            dashed: !hasFile,
          ),
          child: Material(
            color: hasFile
                ? AppColors.primaryTint(context.theme.brightness)
                : context.colors.surface,
            borderRadius: AppRadius.borderLg,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              borderRadius: AppRadius.borderLg,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    if (hasFile && file != null)
                      ClipRRect(
                        borderRadius: AppRadius.borderMd,
                        child: Image.file(
                          file!,
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _iconBadge(context),
                        ),
                      )
                    else
                      _iconBadge(context),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hasFile ? fileName! : l10n.uploadPhotoHint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.bodyLarge?.copyWith(
                              fontWeight: hasFile
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: hasFile ? null : AppColors.textHint,
                            ),
                          ),
                          if (hasFile) ...[
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              l10n.changePhoto,
                              style: context.textTheme.bodySmall?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (hasFile && onRemove != null)
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        color: AppColors.error,
                        tooltip: l10n.removePhoto,
                        onPressed: () async {
                          final confirmed = await showConfirmDeleteDialog(
                            context,
                            title: l10n.permanentDeleteConfirmTitle,
                            body: l10n.photoDeleteConfirmBody,
                            confirmLabel: l10n.removePhoto,
                          );
                          if (confirmed) onRemove!();
                        },
                      )
                    else
                      Icon(
                        Icons.cloud_upload_outlined,
                        color: context.colors.onSurfaceVariant,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            errorText!,
            style: context.textTheme.bodySmall?.copyWith(
              color: AppColors.error,
            ),
          ),
        ],
      ],
    );
  }

  Widget _iconBadge(BuildContext context) => Container(
    width: 56,
    height: 56,
    decoration: BoxDecoration(
      color: AppColors.primaryTint(context.theme.brightness),
      borderRadius: AppRadius.borderMd,
    ),
    child: const Icon(Icons.badge_outlined, color: AppColors.primary, size: 28),
  );
}

/// Rounded-rectangle border, dashed while the card is empty (classic
/// upload drop-zone look) and solid once a photo is picked.
class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({
    required this.color,
    required this.radius,
    required this.dashed,
  });

  final Color color;
  final double radius;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    if (!dashed) {
      canvas.drawRRect(rrect, paint);
      return;
    }
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 7), paint);
        distance += 12;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.color != color || old.radius != radius || old.dashed != dashed;
}

import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Ahmed's rule (2026-12-29): no detailed explanation text sits
/// visible under a card or title. When an explanation is needed,
/// an info icon on the LEFT side of the card/title opens it in a
/// sheet. Errors, consequential warnings, price amounts, terms
/// and code instructions stay visible and never use this.
class InfoExplanationButton extends StatelessWidget {
  const InfoExplanationButton({
    super.key,
    required this.title,
    required this.body,
    this.color,
  });

  /// Sheet heading — usually the card/title the icon sits on.
  final String title;

  /// The explanation, shown only inside the sheet.
  final String body;

  final Color? color;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: context.l10n.infoExplanationTooltip,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      icon: Icon(
        Icons.info_outline,
        size: 22,
        color: color ?? AppColors.primary,
      ),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        elevation: 0,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xxl),
          ),
        ),
        builder: (sheetContext) {
          final theme = Theme.of(sheetContext);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.xxl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title, style: theme.textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    body,
                    style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  FilledButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.borderLg,
                      ),
                    ),
                    child: Text(sheetContext.l10n.ok),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A section title with its explanation behind an info icon on
/// the physical LEFT side (both locales), never as text under
/// the title.
class TitleWithInfoExplanation extends StatelessWidget {
  const TitleWithInfoExplanation({
    super.key,
    required this.title,
    required this.infoBody,
    this.style,
    this.infoTitle,
    this.infoColor,
  });

  final String title;
  final String infoBody;
  final TextStyle? style;

  /// Sheet heading; defaults to [title].
  final String? infoTitle;

  final Color? infoColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      // Physical left for the icon even in RTL.
      textDirection: TextDirection.ltr,
      children: [
        InfoExplanationButton(
          title: infoTitle ?? title,
          body: infoBody,
          color: infoColor,
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(child: Text(title, style: style)),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../widgets/auth_card.dart';

/// «الشروط والأحكام» (spec §3.1) — reachable from the register
/// and login screens. The two clauses are the owner's words:
/// the user is responsible for the data they enter, and a wrong
/// location means a fine or a ban, depending on the situation.
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AuthCard(
      title: l10n.termsTitle,
      children: [
        _Clause(number: '1', text: l10n.termsClause1),
        const SizedBox(height: AppSpacing.md),
        _Clause(number: '2', text: l10n.termsClause2),
      ],
    );
  }
}

class _Clause extends StatelessWidget {
  const _Clause({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: theme.dividerColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: theme.textTheme.labelLarge?.copyWith(
                color: AppColors.white,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(text, style: theme.textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
}

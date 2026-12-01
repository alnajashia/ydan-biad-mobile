import 'package:flutter/material.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../auth/domain/entities/app_user.dart';

/// Read-only view of the signed-in user's data (from the
/// backend's UserResource) — editing endpoints are a backend
/// decision for later.
class PersonalInfoScreen extends StatelessWidget {
  const PersonalInfoScreen({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final statusLabel = switch (user.status) {
      UserStatus.active => l10n.statusActive,
      UserStatus.suspended => l10n.statusSuspended,
      UserStatus.inactive => l10n.statusInactive,
      null => '—',
    };
    final rows = <(String, String)>[
      (l10n.fullNameLabel, user.fullName),
      (l10n.phoneLabel, user.phone),
      if (user.gender != null)
        (
          l10n.genderLabel,
          user.gender == Gender.male ? l10n.genderMale : l10n.genderFemale,
        ),
      (l10n.statusLabel, statusLabel),
      if (user.identityType != null)
        (
          l10n.identityTypeLabel,
          user.identityType == IdentityType.nationalId
              ? l10n.identityNationalId
              : l10n.identityPassport,
        ),
      if (user.identityNumber != null)
        (l10n.identityNumberLabel, user.identityNumber!),
      if (user.identityExpiryDate != null)
        (l10n.identityExpiryLabel, user.identityExpiryDate!),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.personalInfo)),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.page),
          itemCount: rows.length,
          separatorBuilder: (_, _) => const Divider(),
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    rows[i].$1,
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ),
                Text(rows[i].$2, style: context.textTheme.bodyLarge),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

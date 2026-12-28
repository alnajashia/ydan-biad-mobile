import 'package:flutter/material.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../auth/domain/entities/app_user.dart';
import 'account_edit_request_screen.dart';

/// Read-only view of the signed-in user's data inside a clean
/// surface card. There is no direct edit anywhere: changing
/// personal data goes through the account-edit request.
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm,
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < rows.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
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
                              const SizedBox(width: AppSpacing.md),
                              Flexible(
                                child: Text(
                                  rows[i].$2,
                                  textAlign: TextAlign.end,
                                  style: context.textTheme.titleSmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: l10n.accountEditRequest,
                icon: Icons.edit_note_outlined,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AccountEditRequestScreen(user: user),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

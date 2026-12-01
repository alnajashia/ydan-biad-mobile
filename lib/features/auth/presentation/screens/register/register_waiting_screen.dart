import 'package:flutter/material.dart';

import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../widgets/auth_card.dart';
import '../../widgets/form_button.dart';

/// The end of registration (Ahmed's screen): the account was
/// created and is under review — new backend accounts start
/// `suspended` until an admin activates them, so the only way
/// forward is back to login.
class RegisterWaitingScreen extends StatelessWidget {
  const RegisterWaitingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AuthCard(
      title: l10n.waitingTitle,
      children: [
        Text(
          l10n.waitingBody,
          textAlign: TextAlign.center,
          style: context.textTheme.bodyLarge,
        ),
        const SizedBox(height: AppSpacing.xl),
        FormButton(
          buttonName: l10n.waitingAction,
          functionName: () =>
              Navigator.of(context).popUntil((route) => route.isFirst),
        ),
      ],
    );
  }
}

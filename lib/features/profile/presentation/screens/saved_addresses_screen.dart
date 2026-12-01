import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_spacing.dart';

/// Saved addresses — the backend's CustomerResource already
/// carries city/district/current_address fields, but no endpoint
/// manages a list of addresses yet, so this is an honest empty
/// state until the backend grows one.
class SavedAddressesScreen extends StatelessWidget {
  const SavedAddressesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.savedAddresses)),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.location_off_outlined,
                  size: 56,
                  color: context.colors.onSurfaceVariant,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  context.l10n.savedAddressesEmpty,
                  textAlign: TextAlign.center,
                  style: context.textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

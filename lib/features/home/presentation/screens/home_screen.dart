import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../widgets/shipment_card.dart';
import '../widgets/stat_card.dart';

/// The home tab — Ahmed's design (hero card, three counters,
/// prices banner, latest shipments), restyled to the app theme
/// and fed by the session: the greeting and avatar come from the
/// signed-in user, or show the guest welcome in guest mode.
/// The counters and shipments are his sample data until a real
/// shipments API exists in the backend.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onCreateShipment});

  /// The shell decides what creating a shipment means (guests
  /// are sent to sign in first).
  final VoidCallback onCreateShipment;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, authState) {
        final user = authState is AuthAuthenticated ? authState.user : null;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        user?.fullName ?? l10n.homeGuestGreeting,
                        style: context.textTheme.headlineSmall,
                      ),
                    ),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.primary),
                      ),
                      child: Center(
                        child: Text(
                          user?.initial ??
                              (Localizations.localeOf(context).languageCode ==
                                      'ar'
                                  ? 'ي'
                                  : 'Y'),
                          style: context.textTheme.titleMedium?.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: AppSpacing.cardPadding,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: AppRadius.borderLg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // The hero card keeps its light brand tint in
                      // BOTH themes, so its text stays dark in both.
                      Text(
                        l10n.homeHeroTitle,
                        style: context.textTheme.titleLarge?.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.homeHeroBody,
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppButton(
                        label: l10n.homeCreateShipment,
                        onPressed: onCreateShipment,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(count: '3', label: l10n.homeStatShipping),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: StatCard(count: '1', label: l10n.homeStatAtBranch),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: StatCard(
                        count: '5',
                        label: l10n.homeStatDelivered,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Material(
                  color: AppColors.primaryLight,
                  borderRadius: AppRadius.borderMd,
                  child: InkWell(
                    onTap: () => _showPrices(context),
                    borderRadius: AppRadius.borderMd,
                    child: Padding(
                      padding: AppSpacing.cardPadding,
                      child: Row(
                        children: [
                          const Icon(
                            Icons.payments_outlined,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              l10n.homePrices,
                              style: context.textTheme.titleMedium?.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            color: AppColors.primary,
                            size: 28,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(l10n.homeLatest, style: context.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                ShipmentCard(
                  id: '1028',
                  route: 'صنعاء ← تعز',
                  status: l10n.statusOnTheWay,
                ),
                const SizedBox(height: AppSpacing.md),
                ShipmentCard(
                  id: '1025',
                  route: 'عدن ← صنعاء',
                  status: l10n.homeStatDelivered,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPrices(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(context.l10n.homePrices),
        content: Text(context.l10n.pricesDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.ok),
          ),
        ],
      ),
    );
  }
}

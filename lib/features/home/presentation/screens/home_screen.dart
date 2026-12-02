import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../widgets/shipment_card.dart';
import '../widgets/stat_card.dart';

/// The home tab — clean elevated hierarchy inspired by modern Arabic
/// fintech/logistics apps: bold greeting header, high-contrast brand
/// hero card, three elevated stat counters, prices action card, and
/// latest shipments.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onCreateShipment});

  /// The shell decides what creating a shipment means (guests
  /// are sent to sign in first).
  final VoidCallback onCreateShipment;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, authState) {
        final user = authState is AuthAuthenticated ? authState.user : null;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.lg,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top greeting header
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        user?.fullName ?? l10n.homeGuestGreeting,
                        style: context.textTheme.headlineMedium,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppColors.primaryTint(theme.brightness),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.35),
                          width: 1.5,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          user?.initial ??
                              (Localizations.localeOf(context).languageCode ==
                                      'ar'
                                  ? 'ي'
                                  : 'Y'),
                          style: context.textTheme.titleLarge?.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),

                // Signature high-contrast brand Hero Card (crisp white text on rich brand gradient)
                Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    gradient: AppColors.heroGradient,
                    borderRadius: AppRadius.borderXl,
                    boxShadow: isDark ? AppShadows.none : AppShadows.brand,
                  ),
                  child: Stack(
                    children: [
                      PositionedDirectional(
                        end: -28,
                        top: -28,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.white.withValues(alpha: 0.10),
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        start: -24,
                        bottom: -36,
                        child: Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.white.withValues(alpha: 0.08),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.homeHeroTitle,
                              style: context.textTheme.headlineSmall?.copyWith(
                                color: AppColors.white,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              l10n.homeHeroBody,
                              style: context.textTheme.bodyMedium?.copyWith(
                                color: AppColors.white.withValues(alpha: 0.92),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: onCreateShipment,
                                icon: const Icon(
                                  Icons.add_box_outlined,
                                  size: 20,
                                ),
                                label: Text(l10n.homeCreateShipment),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.white,
                                  foregroundColor: AppColors.primaryDark,
                                  elevation: 0,
                                  minimumSize: const Size.fromHeight(50),
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: AppRadius.borderLg,
                                  ),
                                  textStyle: context.textTheme.labelLarge,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                // Three elevated stat counters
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

                // Prices banner — crisp elevated surface card with tinted icon badge
                Container(
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    borderRadius: AppRadius.borderLg,
                    border: Border.all(color: context.theme.dividerColor),
                    boxShadow: isDark ? AppShadows.none : AppShadows.card,
                  ),
                  child: Material(
                    color: AppColors.transparent,
                    borderRadius: AppRadius.borderLg,
                    child: InkWell(
                      onTap: () => _showPrices(context),
                      borderRadius: AppRadius.borderLg,
                      child: Padding(
                        padding: AppSpacing.cardPadding,
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.primaryTint(theme.brightness),
                                borderRadius: AppRadius.borderMd,
                              ),
                              child: const Icon(
                                Icons.payments_outlined,
                                color: AppColors.primary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                l10n.homePrices,
                                style: context.textTheme.titleMedium,
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right,
                              color: AppColors.primary,
                              size: 26,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),

                // Latest shipments section
                Text(l10n.homeLatest, style: context.textTheme.headlineSmall),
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

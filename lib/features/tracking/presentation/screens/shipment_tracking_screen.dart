import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../shipment_history/presentation/screens/shipments_history_screen.dart';

/// شاشة «تتبع» — حالة شحنة واحدة بخط زمني.
/// البيانات المعروضة عينة من التصميم (#1028) حتى يُربط تتبع حقيقي.
class ShipmentTrackingScreen extends StatelessWidget {
  const ShipmentTrackingScreen({super.key, this.onNavTap});

  final ValueChanged<int>? onNavTap;

  void _onNavTap(BuildContext context, int index) {
    final external = onNavTap;
    if (external != null) {
      external(index);
      return;
    }
    switch (index) {
      case 0:
        Navigator.of(context).popUntil((route) => route.isFirst);
      case 1:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ShipmentsHistoryScreen()),
        );
      case 2:
        break;
      default:
        Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.trackingTitle('1028'))),
      bottomNavigationBar: onNavTap == null
          ? AppBottomNav(currentIndex: 2, onTap: (i) => _onNavTap(context, i))
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // High-contrast Route Status Card (crisp white text on rich brand gradient)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  gradient: AppColors.heroGradient,
                  borderRadius: AppRadius.borderXl,
                  boxShadow: isDark ? AppShadows.none : AppShadows.brand,
                ),
                child: Column(
                  children: [
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: AppRadius.borderPill,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.local_shipping_outlined,
                                size: 16,
                                color: AppColors.primaryDark,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                context.l10n.statusOnTheWay,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          context.l10n.evToDestination,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.white.withValues(alpha: 0.92),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'صنعاء',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            color: AppColors.white.withValues(alpha: 0.9),
                            size: 24,
                          ),
                        ),
                        Text(
                          'تعز',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      context.l10n.trackExpected,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.white.withValues(alpha: 0.88),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              // Sender / recipient / parcels / weight
              Row(
                children: [
                  Expanded(
                    child: _InfoCard(
                      label: context.l10n.trackSender,
                      value: 'أحمد محمد',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _InfoCard(
                      label: context.l10n.revRecipient,
                      value: 'محمد عبدالله',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _InfoCard(
                      label: context.l10n.trackParcelsCount,
                      value: context.l10n.parcelsCountLabel(3),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _InfoCard(
                      label: context.l10n.totalWeight,
                      value: context.l10n.weightKg('8.5'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxl),
              Text(
                context.l10n.trackStatus,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.lg),
              _TimelineEvent(
                title: context.l10n.evCreated,
                date: '20 سبتمبر، 09:00 ص',
                state: _EventState.done,
                isFirst: true,
              ),
              _TimelineEvent(
                title: context.l10n.evCourier,
                date: '20 سبتمبر، 10:30 ص',
                state: _EventState.done,
              ),
              _TimelineEvent(
                title: context.l10n.evArrivedSanaa,
                date: '20 سبتمبر، 12:15 م',
                state: _EventState.done,
              ),
              _TimelineEvent(
                title: context.l10n.evDeparted,
                date: 'اليوم، 08:00 ص',
                state: _EventState.current,
              ),
              _TimelineEvent(
                title: context.l10n.evReadyTaiz,
                date: context.l10n.soonLabel,
                state: _EventState.pending,
                isLast: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.bodySmall),
            const SizedBox(height: AppSpacing.xs),
            Text(value, style: theme.textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}

enum _EventState { done, current, pending }

/// One event on the tracking timeline: teal when done, brand orange
/// with subtle halo for the current step, muted grey when pending.
class _TimelineEvent extends StatelessWidget {
  const _TimelineEvent({
    required this.title,
    required this.date,
    required this.state,
    this.isFirst = false,
    this.isLast = false,
  });

  final String title;
  final String date;
  final _EventState state;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dotColor = switch (state) {
      _EventState.done => AppColors.secondary,
      _EventState.current => AppColors.primary,
      _EventState.pending => theme.colorScheme.outline,
    };
    final titleColor = switch (state) {
      _EventState.done => AppColors.secondary,
      _EventState.current => AppColors.primary,
      _EventState.pending => theme.colorScheme.onSurfaceVariant,
    };
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                const SizedBox(height: 3),
                Container(
                  width: state == _EventState.current ? 18 : 14,
                  height: state == _EventState.current ? 18 : 14,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                    boxShadow: state == _EventState.current
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.30),
                              blurRadius: 8,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2.5,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: state == _EventState.done
                          ? AppColors.secondary.withValues(alpha: 0.45)
                          : theme.colorScheme.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: titleColor,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(date, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

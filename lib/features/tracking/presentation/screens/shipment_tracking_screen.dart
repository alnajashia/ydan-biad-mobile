import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../shipment_history/presentation/screens/shipments_history_screen.dart';

/// شاشة «تتبع» — حالة شحنة واحدة بخط زمني (تصميمه المعتمد).
/// البيانات المعروضة عينة من التصميم (#1028) حتى يُربط تتبع حقيقي.
class ShipmentTrackingScreen extends StatelessWidget {
  const ShipmentTrackingScreen({super.key});

  void _onNavTap(BuildContext context, int index) {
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
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('شاشة الحساب لم تُبنَ بعد')),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('تتبع #1028')),
      bottomNavigationBar: AppBottomNav(
        currentIndex: 2,
        onTap: (i) => _onNavTap(context, i),
      ),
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
              // Route status card
              Container(
                width: double.infinity,
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: AppRadius.borderLg,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: AppRadius.borderPill,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.flight_takeoff,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                'في الطريق',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          'إلى الوجهة',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('صنعاء', style: theme.textTheme.headlineMedium),
                        const SizedBox(width: AppSpacing.xxl),
                        Text('تعز', style: theme.textTheme.headlineMedium),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'الوقت المتوقع للتسليم: غداً، 02:00 م',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              // Sender / recipient / parcels / weight
              const Row(
                children: [
                  Expanded(
                    child: _InfoCard(label: 'المرسل', value: 'أحمد محمد'),
                  ),
                  SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _InfoCard(label: 'المستلم', value: 'محمد عبدالله'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Row(
                children: [
                  Expanded(
                    child: _InfoCard(label: 'عدد الطرود', value: '3 طرود'),
                  ),
                  SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _InfoCard(label: 'الوزن الإجمالي', value: '8.5 كجم'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('حالة الشحنة', style: theme.textTheme.titleLarge),
              const SizedBox(height: AppSpacing.lg),
              const _TimelineEvent(
                title: 'تم إنشاء الطلب',
                date: '20 سبتمبر، 09:00 ص',
                state: _EventState.done,
                isFirst: true,
              ),
              const _TimelineEvent(
                title: 'استلمها الموصّل (المندوب)',
                date: '20 سبتمبر، 10:30 ص',
                state: _EventState.done,
              ),
              const _TimelineEvent(
                title: 'وصلت إلى فرع صنعاء (الرئيسي)',
                date: '20 سبتمبر، 12:15 م',
                state: _EventState.done,
              ),
              const _TimelineEvent(
                title: 'غادرت باتجاه (تعز)',
                date: 'اليوم، 08:00 ص',
                state: _EventState.current,
              ),
              const _TimelineEvent(
                title: 'جاهزة للاستلام في فرع تعز',
                date: 'قريباً',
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
            Text(label, style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(value, style: theme.textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}

enum _EventState { done, current, pending }

/// One event on the tracking timeline: a dot on a vertical line,
/// turquoise when done, orange for the current step, grey pending.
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
      _EventState.pending => theme.colorScheme.outlineVariant,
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
          Column(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: state == _EventState.done
                        ? AppColors.secondary.withValues(alpha: 0.4)
                        : theme.colorScheme.outlineVariant,
                  ),
                ),
            ],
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
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: titleColor,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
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

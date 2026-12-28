import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../notifications/presentation/screens/notifications_screen.dart';
import '../../../shipment_lifecycle/presentation/screens/prices_screen.dart';
import '../../../shipment_lifecycle/presentation/shipment_status_map.dart';
import '../../../tracking/presentation/screens/shipment_tracking_screen.dart';
import '../widgets/shipment_card.dart';
import '../widgets/stat_card.dart';

/// The home tab — wired to `GET /api/customer/dashboard` for
/// signed-in customers (with pull-to-refresh). Pending
/// activation: everything below the header is disabled; the
/// notifications bell stays live.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onCreateShipment});

  final VoidCallback onCreateShipment;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  CustomerDashboardData? _dashboard;
  int _pendingUnread = 0;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  bool _loadInFlight = false;

  Future<void> _loadDashboard() async {
    if (!mounted || _loadInFlight) return;
    _loadInFlight = true;
    try {
      await _loadDashboardInner();
    } finally {
      _loadInFlight = false;
    }
  }

  Future<void> _loadDashboardInner() async {
    if (!mounted) return;
    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthAuthenticated) return;
    if (!sl.isRegistered<CustomerApiService>()) return;
    if (authState.user.isPendingActivation) {
      // Dashboard is locked while pending; notifications are
      // not — keep the bell badge honest from them.
      try {
        final items = await sl<CustomerApiService>().getNotifications();
        if (mounted) {
          setState(() => _pendingUnread = items.where((n) => !n.isRead).length);
        }
      } catch (_) {}
      return;
    }

    setState(() => _loading = true);
    try {
      final data = await sl<CustomerApiService>().getDashboard();
      if (mounted) setState(() => _dashboard = data);
    } catch (_) {
      // Keep previous or fallback counts silently if backend is unreachable.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _localizedStatus(BuildContext context, String status) =>
      shipmentStatusLabel(status, context.l10n);

  /// «مرحباً» + first and last name only (Ahmed), never the
  /// full multi-part name in the home header.
  String _greeting(String? fullName) {
    final parts = (fullName ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'مرحباً';
    final name = parts.length == 1
        ? parts.first
        : '${parts.first} ${parts.last}';
    return 'مرحباً، $name';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthAuthenticated) _loadDashboard();
      },
      builder: (context, authState) {
        final user = authState is AuthAuthenticated ? authState.user : null;
        final pending = user?.isPendingActivation ?? false;
        final stats = _dashboard;
        // Unknown (not loaded / load failed) reads «—», never a
        // fabricated 0 that claims the customer has no shipments.
        final inTransitCount = stats != null ? '${stats.inTransit}' : '—';
        final atBranchCount = stats != null ? '${stats.atBranch}' : '—';
        final deliveredCount = stats != null ? '${stats.delivered}' : '—';
        final unreadCount = stats?.unreadNotifications ?? _pendingUnread;

        return SafeArea(
          child: RefreshIndicator(
            onRefresh: _loadDashboard,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.lg,
                AppSpacing.page,
                AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top greeting header + notifications bell + avatar
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _greeting(user?.fullName),
                          style: context.textTheme.headlineMedium,
                        ),
                      ),
                      if (user != null) ...[
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: context.colors.surface,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: context.theme.dividerColor,
                                ),
                                boxShadow: isDark
                                    ? AppShadows.none
                                    : AppShadows.card,
                              ),
                              child: IconButton(
                                icon: const Icon(
                                  Icons.notifications_outlined,
                                  size: 22,
                                ),
                                onPressed: () async {
                                  final auth = context.read<AuthCubit>();
                                  await Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const NotificationsScreen(),
                                    ),
                                  );
                                  if (!mounted) return;
                                  await auth.refreshProfile();
                                  _loadDashboard();
                                },
                              ),
                            ),
                            if (unreadCount > 0)
                              PositionedDirectional(
                                top: -2,
                                end: -2,
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minWidth: 20,
                                    minHeight: 20,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 2,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    unreadCount > 9 ? '9+' : '$unreadCount',
                                    style: const TextStyle(
                                      color: AppColors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      height: 1,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: AppSpacing.sm),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AbsorbPointer(
                    absorbing: pending,
                    child: Opacity(
                      opacity: pending ? 0.45 : 1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // High-contrast brand Hero Card
                          Container(
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: AppRadius.borderXl,
                              boxShadow: isDark
                                  ? AppShadows.none
                                  : AppShadows.brand,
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
                                      color: AppColors.white.withValues(
                                        alpha: 0.10,
                                      ),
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
                                      color: AppColors.white.withValues(
                                        alpha: 0.08,
                                      ),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(AppSpacing.xl),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        l10n.homeHeroTitle,
                                        style: context.textTheme.headlineSmall
                                            ?.copyWith(color: AppColors.white),
                                      ),
                                      const SizedBox(height: AppSpacing.xl),
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton.icon(
                                          onPressed: widget.onCreateShipment,
                                          icon: const Icon(
                                            Icons.add_box_outlined,
                                            size: 20,
                                          ),
                                          label: Text(l10n.homeCreateShipment),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.white,
                                            foregroundColor:
                                                AppColors.primaryDark,
                                            elevation: 0,
                                            minimumSize: const Size.fromHeight(
                                              50,
                                            ),
                                            shape: const RoundedRectangleBorder(
                                              borderRadius: AppRadius.borderLg,
                                            ),
                                            textStyle:
                                                context.textTheme.labelLarge,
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
                                child: StatCard(
                                  count: inTransitCount,
                                  label: l10n.homeStatShipping,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: StatCard(
                                  count: atBranchCount,
                                  label: l10n.homeStatAtBranch,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: StatCard(
                                  count: deliveredCount,
                                  label: l10n.homeStatDelivered,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Prices banner
                          Container(
                            decoration: BoxDecoration(
                              color: context.colors.surface,
                              borderRadius: AppRadius.borderLg,
                              border: Border.all(
                                color: context.theme.dividerColor,
                              ),
                              boxShadow: isDark
                                  ? AppShadows.none
                                  : AppShadows.card,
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
                                          color: AppColors.primaryTint(
                                            theme.brightness,
                                          ),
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
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.homeLatest,
                                  style: context.textTheme.headlineSmall,
                                ),
                              ),
                              if (_loading)
                                const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          if (stats != null && stats.latestShipments.isNotEmpty)
                            for (final s in stats.latestShipments) ...[
                              ShipmentCard(
                                id: s.displayTrackingNumber,
                                route: s.routeLabelFor(
                                  l10n.senderBranchPending,
                                ),
                                status: _localizedStatus(context, s.status),
                                weightLabel:
                                    Formatters.weightValue(
                                          s.effectiveTotalWeight,
                                        ) ==
                                        null
                                    ? l10n.weightPending
                                    : l10n.weightKg(
                                        Formatters.weightValue(
                                          s.effectiveTotalWeight,
                                        )!,
                                      ),
                                priceLabel:
                                    Formatters.priceValue(
                                          s.effectiveTotalPrice,
                                        ) ==
                                        null
                                    ? l10n.pricePending
                                    : l10n.priceRial(
                                        Formatters.priceValue(
                                          s.effectiveTotalPrice,
                                        )!,
                                      ),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ShipmentTrackingScreen(
                                      initialTrackingNumber: s.trackingNumber,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ]
                          else
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.xl,
                              ),
                              child: Text(
                                l10n.histEmpty,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showPrices(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const PricesScreen()));
  }
}

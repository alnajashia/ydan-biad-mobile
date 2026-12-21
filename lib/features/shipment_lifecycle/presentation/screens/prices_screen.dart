import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/services/reference_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_states.dart';

/// «أسعار الشحن» — every row comes from
/// `GET /customer/reference/prices` (the `shipping_prices`
/// table). No hard-coded prices anywhere: while loading a
/// spinner, on failure an error with retry, and offline the last
/// cached copy is shown with a note that it is cached.
class PricesScreen extends StatefulWidget {
  const PricesScreen({super.key});

  @override
  State<PricesScreen> createState() => _PricesScreenState();
}

class _PricesScreenState extends State<PricesScreen>
    with WidgetsBindingObserver {
  List<ShippingPriceRow> _prices = const [];
  bool _loading = true;
  bool _fromCache = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back in the app: prices the admin just changed must show.
    if (state == AppLifecycleState.resumed) _load(force: true);
  }

  bool _loadInFlight = false;

  Future<void> _load({bool force = false}) async {
    if (_loadInFlight) return;
    _loadInFlight = true;
    try {
      await _loadInner(force: force);
    } finally {
      _loadInFlight = false;
    }
  }

  Future<void> _loadInner({bool force = false}) async {
    // A resume/pull refresh keeps the list on screen.
    if (_prices.isEmpty) setState(() => _loading = true);
    setState(() {
      _error = null;
      _fromCache = false;
    });
    if (!sl.isRegistered<CustomerApiService>()) {
      setState(() {
        _loading = false;
        _error = context.l10n.pricesLoadError;
      });
      return;
    }
    final api = sl<CustomerApiService>();
    try {
      final prices = await api.getPrices(forceRefresh: force);
      if (!mounted) return;
      setState(() {
        _prices = prices;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      // A failed silent refresh keeps the prices already shown.
      if (_prices.isNotEmpty) {
        setState(() => _loading = false);
        return;
      }
      final cached = await api.getCachedPrices();
      if (!mounted) return;
      setState(() {
        _prices = cached;
        _loading = false;
        _fromCache = cached.isNotEmpty;
        if (cached.isEmpty) _error = context.l10n.pricesLoadError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.pricesTitle)),
      body: SafeArea(
        child: _loading
            ? const AppLoading()
            : _error != null && _prices.isEmpty
            ? AppErrorView(message: _error!, onRetry: _load)
            : RefreshIndicator(
                onRefresh: () => _load(force: true),
                child: _prices.isEmpty
                    ? ListView(
                        children: [
                          SizedBox(
                            height: 260,
                            child: AppEmptyView(
                              message: context.l10n.pricesEmpty,
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          AppSpacing.lg,
                          AppSpacing.page,
                          AppSpacing.xxl,
                        ),
                        itemCount: _prices.length + (_fromCache ? 1 : 0),
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, i) {
                          if (_fromCache && i == 0) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.lg,
                                vertical: AppSpacing.md,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.infoTint(theme.brightness),
                                borderRadius: AppRadius.borderMd,
                                border: Border.all(
                                  color: AppColors.info.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.cloud_off_outlined,
                                    size: 20,
                                    color: isDark
                                        ? AppColors.infoLight
                                        : AppColors.info,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      context.l10n.pricesCachedNote,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: isDark
                                                ? AppColors.infoLight
                                                : AppColors.info,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          final row = _prices[i - (_fromCache ? 1 : 0)];
                          return _PriceCard(row: row);
                        },
                      ),
              ),
      ),
    );
  }
}

class _PriceCard extends StatelessWidget {
  const _PriceCard({required this.row});

  final ShippingPriceRow row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: theme.dividerColor),
        boxShadow: isDark ? AppShadows.none : AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primaryTint(theme.brightness),
                  borderRadius: AppRadius.borderMd,
                ),
                child: const Icon(
                  Icons.local_shipping_outlined,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(row.routeLabel, style: theme.textTheme.titleMedium),
              ),
            ],
          ),
          const Divider(height: AppSpacing.xl),
          if (row.price != null)
            _PriceLine(
              label: context.l10n.priceFlat,
              value: Formatters.money(row.price!),
            ),
          if (row.pricePerKg != null) ...[
            if (row.price != null) const SizedBox(height: AppSpacing.sm),
            _PriceLine(
              label: context.l10n.pricePerKgLabel,
              value: Formatters.money(row.pricePerKg!),
            ),
          ],
          if (row.price == null && row.pricePerKg == null)
            Text(context.l10n.pricesEmpty, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _PriceLine extends StatelessWidget {
  const _PriceLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: theme.textTheme.bodyMedium),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            color: AppColors.primaryTint(theme.brightness),
            borderRadius: AppRadius.borderPill,
          ),
          child: Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              color: isDark ? AppColors.primaryLight : AppColors.primaryDark,
            ),
          ),
        ),
      ],
    );
  }
}

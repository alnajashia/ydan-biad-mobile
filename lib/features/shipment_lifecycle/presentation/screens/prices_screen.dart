import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/services/reference_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/info_explanation.dart';

/// «أسعار الشحن» — two sections, both live from the server:
/// «سعر التوصيل داخل المدينة» (the intra-city fee the sender
/// pays when the courier collects from his home, from
/// `GET /customer/reference/cities` city/district
/// `delivery_price`) and the intercity route prices from
/// `GET /customer/reference/prices`. No hard-coded prices
/// anywhere: while loading a spinner, on failure an error with
/// retry, and offline the last cached copy is shown with a note
/// that it is cached. Only cities/districts that actually have
/// a delivery price are shown (Ahmed, 2026-12-30) — unpriced
/// places are hidden, like the shipping prices below. This fee is the sender's home
/// pickup — the recipient's app-requested home delivery is a
/// separate, free rule and is not priced here.
class PricesScreen extends StatefulWidget {
  const PricesScreen({super.key});

  @override
  State<PricesScreen> createState() => _PricesScreenState();
}

class _PricesScreenState extends State<PricesScreen>
    with WidgetsBindingObserver {
  List<ShippingPriceRow> _prices = const [];
  List<ReferenceCity> _cities = const [];
  CustomerProfile? _profile;
  String _query = '';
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
    if (_prices.isEmpty && _cities.isEmpty) {
      setState(() => _loading = true);
    }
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
    // The profile only decides which city is highlighted first;
    // its failure must never hide the prices themselves.
    CustomerProfile? profile;
    try {
      profile = await api.getProfile();
    } catch (_) {
      profile = _profile;
    }
    try {
      // Each section loads on its own: a cities failure must not
      // hide the route prices, and vice versa.
      List<ShippingPriceRow>? prices;
      List<ReferenceCity>? cities;
      Object? failure;
      try {
        prices = await api.getPrices(forceRefresh: force);
      } catch (e) {
        failure = e;
      }
      try {
        cities = await api.getCities(forceRefresh: force);
      } catch (e) {
        failure ??= e;
      }
      if (prices == null && cities == null) {
        throw failure ?? StateError('prices load failed');
      }
      if (!mounted) return;
      setState(() {
        if (prices != null) _prices = prices;
        if (cities != null) _cities = cities;
        _profile = profile;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      // A failed silent refresh keeps the prices already shown.
      if (_prices.isNotEmpty || _cities.isNotEmpty) {
        setState(() {
          _profile = profile;
          _loading = false;
        });
        return;
      }
      final cachedPrices = await api.getCachedPrices();
      final cachedCities = await api.getCachedCities();
      if (!mounted) return;
      setState(() {
        _prices = cachedPrices;
        _cities = cachedCities;
        _profile = profile;
        _loading = false;
        _fromCache = cachedPrices.isNotEmpty || cachedCities.isNotEmpty;
        if (cachedPrices.isEmpty && cachedCities.isEmpty) {
          _error = context.l10n.pricesLoadError;
        }
      });
    }
  }

  /// The customer's registered city/district, resolved against
  /// the live reference list — shown first so he sees his own
  /// intra-city fee without searching.
  (ReferenceCity, ReferenceDistrict?)? get _myPlace {
    final profile = _profile;
    if (profile?.cityId == null) return null;
    for (final city in _cities) {
      if (city.id != profile!.cityId) continue;
      ReferenceDistrict? district;
      for (final d in city.districts) {
        if (d.id == profile.districtId) district = d;
      }
      return (city, district);
    }
    return null;
  }

  /// Only places with an actual delivery price: a priced city,
  /// or a city with at least one priced district.
  List<ReferenceCity> get _visibleCities {
    final priced = _cities
        .where(
          (c) =>
              c.deliveryPrice != null ||
              c.districts.any((d) => d.deliveryPrice != null),
        )
        .toList();
    final q = _query.trim();
    if (q.isEmpty) return priced;
    return priced
        .where(
          (c) =>
              c.nameAr.contains(q) ||
              (c.nameEn?.contains(q) ?? false) ||
              c.districts.any(
                (d) =>
                    d.nameAr.contains(q) &&
                    (d.deliveryPrice ?? c.deliveryPrice) != null,
              ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = context.l10n;
    final myPlace = _myPlace;
    final visibleCities = _visibleCities;
    return Scaffold(
      appBar: AppHeader(title: l10n.pricesTitle),
      body: SafeArea(
        child: _loading
            ? const AppLoading()
            : _error != null && _prices.isEmpty && _cities.isEmpty
            ? AppErrorView(message: _error!, onRetry: _load)
            : RefreshIndicator(
                onRefresh: () => _load(force: true),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.lg,
                    AppSpacing.page,
                    AppSpacing.xxl,
                  ),
                  children: [
                    if (_fromCache) ...[
                      Container(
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
                                l10n.pricesCachedNote,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: isDark
                                      ? AppColors.infoLight
                                      : AppColors.info,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    // ── سعر التوصيل داخل المدينة ──────────────────
                    // Explanation behind the info icon on the left
                    // of the title, never as text under it.
                    TitleWithInfoExplanation(
                      title: l10n.intraCityPriceTitle,
                      style: theme.textTheme.titleLarge,
                      // Grey info icon, first explanation only
                      // (Ahmed, 2026-12-30).
                      infoColor: theme.colorScheme.onSurfaceVariant,
                      infoBody: l10n.intraCityPriceExplain,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (myPlace != null &&
                        (myPlace.$2?.deliveryPrice ??
                                myPlace.$1.deliveryPrice) !=
                            null) ...[
                      _IntraCityCard(
                        title:
                            '${l10n.myCityPrice}: ${myPlace.$1.nameAr}'
                            '${myPlace.$2 == null ? '' : ' — ${myPlace.$2!.nameAr}'}',
                        price:
                            myPlace.$2?.deliveryPrice ??
                            myPlace.$1.deliveryPrice,
                        highlighted: true,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    TextField(
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: l10n.intraCitySearchHint,
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: AppRadius.borderMd,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (visibleCities.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.lg,
                        ),
                        child: Text(
                          l10n.intraCityNoResults,
                          style: theme.textTheme.bodyMedium,
                        ),
                      )
                    else
                      for (final city in visibleCities) ...[
                        _CityDeliveryCard(
                          city: city,
                          query: _query.trim(),
                          initiallyExpanded:
                              _query.trim().isNotEmpty ||
                              city.id == _profile?.cityId,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    const SizedBox(height: AppSpacing.lg),
                    // ── أسعار الشحن بين المدن ─────────────────────
                    Text(
                      l10n.interCityPriceTitle,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (_prices.isEmpty)
                      Text(l10n.pricesEmpty, style: theme.textTheme.bodyMedium)
                    else
                      for (final row in _prices) ...[
                        _PriceCard(row: row),
                        const SizedBox(height: AppSpacing.md),
                      ],
                  ],
                ),
              ),
      ),
    );
  }
}

/// One intra-city fee line: a place and its fee, or
/// «غير محدد بعد» when the admin has not set one — never zero.
class _IntraCityCard extends StatelessWidget {
  const _IntraCityCard({
    required this.title,
    required this.price,
    this.highlighted = false,
  });

  final String title;
  final double? price;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: highlighted
            ? AppColors.primaryTint(theme.brightness)
            : theme.colorScheme.surface,
        borderRadius: AppRadius.borderLg,
        border: Border.all(
          color: highlighted ? AppColors.primary : theme.dividerColor,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primaryTint(theme.brightness),
              borderRadius: AppRadius.borderMd,
            ),
            child: const Icon(
              Icons.delivery_dining_outlined,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
          const SizedBox(width: AppSpacing.sm),
          Text(
            price == null
                ? context.l10n.priceNotSetYet
                : Formatters.money(price!),
            style: theme.textTheme.titleSmall?.copyWith(
              color: price == null
                  ? theme.colorScheme.onSurfaceVariant
                  : (isDark ? AppColors.primaryLight : AppColors.primaryDark),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// A city and its districts' intra-city fees. The district fee
/// wins; a district without its own fee shows the city's fee,
/// exactly as the server charges it.
class _CityDeliveryCard extends StatelessWidget {
  const _CityDeliveryCard({
    required this.city,
    required this.query,
    required this.initiallyExpanded,
  });

  final ReferenceCity city;
  final String query;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pricedDistricts = city.districts
        .where((d) => (d.deliveryPrice ?? city.deliveryPrice) != null)
        .toList();
    final districts = query.isEmpty || city.nameAr.contains(query)
        ? pricedDistricts
        : pricedDistricts.where((d) => d.nameAr.contains(query)).toList();
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: theme.dividerColor),
      ),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(city.nameAr, style: theme.textTheme.titleMedium),
        subtitle: city.deliveryPrice == null
            ? null
            : Text(
                Formatters.money(city.deliveryPrice!),
                style: theme.textTheme.bodySmall,
              ),
        children: [
          for (final district in districts)
            ListTile(
              dense: true,
              title: Text(district.nameAr),
              trailing: Text(
                Formatters.money(district.deliveryPrice ?? city.deliveryPrice!),
                style: theme.textTheme.titleSmall,
              ),
            ),
        ],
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
    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: theme.dividerColor),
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

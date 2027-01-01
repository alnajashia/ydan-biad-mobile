import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/arabic_count.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../shipment_lifecycle/presentation/shipment_status_map.dart';
import '../../../tracking/data/pinned_tracking_store.dart';
import '../../../tracking/presentation/screens/shipment_tracking_screen.dart';

/// Ahmed's 9 backend status values, in his order (7 journey
/// stages + cancelled/on_hold). Filter chips use his labels.
enum ShipmentStatus {
  awaitingPickup('awaiting_pickup'),
  toSourceBranch('to_source_branch'),
  atSourceBranch('at_source_branch'),
  inTransit('in_transit'),
  atDestinationBranch('at_destination_branch'),
  outForDelivery('out_for_delivery'),
  delivered('delivered'),
  cancelled('cancelled'),
  onHold('on_hold');

  const ShipmentStatus(this.apiValue);
  final String apiValue;

  String labelFor(AppLocalizations l10n) => shipmentStatusLabel(apiValue, l10n);

  static ShipmentStatus fromApi(String value) =>
      ShipmentStatus.values.where((s) => s.apiValue == value).firstOrNull ??
      ShipmentStatus.awaitingPickup;

  /// Badge colors per journey phase.
  (Color, Color) badgeColors(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    return switch (this) {
      ShipmentStatus.awaitingPickup ||
      ShipmentStatus.toSourceBranch ||
      ShipmentStatus.inTransit ||
      ShipmentStatus.outForDelivery => (
        AppColors.infoTint(theme.brightness),
        isDark ? AppColors.infoLight : AppColors.info,
      ),
      ShipmentStatus.atSourceBranch ||
      ShipmentStatus.atDestinationBranch ||
      ShipmentStatus.onHold => (
        AppColors.warningTint(theme.brightness),
        isDark ? AppColors.warningLight : AppColors.warning,
      ),
      ShipmentStatus.delivered => (
        AppColors.successTint(theme.brightness),
        isDark ? AppColors.successLight : AppColors.success,
      ),
      ShipmentStatus.cancelled => (
        AppColors.errorTint(theme.brightness),
        isDark ? AppColors.errorLight : AppColors.error,
      ),
    };
  }
}

class HistoryShipment {
  const HistoryShipment({
    required this.dbId,
    required this.id,
    required this.displayId,
    required this.route,
    this.weightKg,
    this.priceRial,
    this.parcels,
    required this.status,
    this.phone = '',
    this.isFavorite = false,
  });

  final int dbId;

  /// Tracking number (pin/search key); [displayId] is what the
  /// card shows — never the database id.
  final String id;
  final String displayId;
  final String route;
  final double? weightKg;
  final double? priceRial;

  /// Null when unknown — omitted, never fabricated as 0/1.
  final int? parcels;
  final ShipmentStatus status;
  final String phone;
  final bool isFavorite;

  HistoryShipment copyWith({bool? isFavorite}) => HistoryShipment(
    dbId: dbId,
    id: id,
    displayId: displayId,
    route: route,
    weightKg: weightKg,
    priceRial: priceRial,
    parcels: parcels,
    status: status,
    phone: phone,
    isFavorite: isFavorite ?? this.isFavorite,
  );
}

class ShipmentsHistoryScreen extends StatefulWidget {
  const ShipmentsHistoryScreen({super.key, this.onNavTap});

  final ValueChanged<int>? onNavTap;

  @override
  State<ShipmentsHistoryScreen> createState() => ShipmentsHistoryScreenState();
}

class ShipmentsHistoryScreenState extends State<ShipmentsHistoryScreen> {
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';
  ShipmentStatus? _filter;

  /// «المرسلة» (sent by me) vs «الواردة» (addressed to my
  /// account phone as recipient — Ahmed, 2026-12-31: the
  /// recipient never saw his shipments at all).
  bool _incoming = false;
  bool _loading = false;

  /// Exact failure of the latest fetch (null = none). An error
  /// with no items renders the error view with retry — never
  /// the empty state, which would claim «لا توجد شحنات واردة»
  /// when the load simply failed.
  String? _error;

  /// Latest fetch wins: switching «المرسلة»/«الواردة» (or
  /// filter/search) while a fetch is in flight starts a new
  /// generation; a stale response can neither overwrite the
  /// new tab nor clear its loading state.
  int _fetchGeneration = 0;
  List<HistoryShipment> _items = const [];
  Map<String, int> _counts = const {};

  late final PinnedTrackingStore _pinStore =
      sl.isRegistered<PinnedTrackingStore>()
      ? sl<PinnedTrackingStore>()
      : PinnedTrackingStore();

  StreamSubscription<AuthState>? _authSub;
  bool _wasPending = false;

  @override
  void initState() {
    super.initState();
    _pinStore.pins.addListener(_onPinsChanged);
    _pinStore.load();
    _wasPending = context.read<AuthCubit>().isPendingActivation;
    // Activation unlocks this tab: fetch for real then.
    _authSub = context.read<AuthCubit>().stream.listen((state) {
      final pending =
          state is AuthAuthenticated && state.user.isPendingActivation;
      if (_wasPending && !pending && state is AuthAuthenticated) {
        _fetch();
      }
      _wasPending = pending;
    });
    _fetch();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    _authSub?.cancel();
    _pinStore.pins.removeListener(_onPinsChanged);
    super.dispose();
  }

  /// Bottom-nav search action: focus the search field.
  void focusSearch() => _searchFocus.requestFocus();

  void _onPinsChanged() {
    if (mounted) setState(() {});
  }

  /// «تتبع الشحنة» — pins the shipment into the tracking tab (or
  /// removes it when already pinned). Pins persist in pin order via
  /// [PinnedTrackingStore].
  final Set<String> _pinning = {};
  final Set<int> _favoriting = {};

  Future<void> _togglePin(HistoryShipment item) async {
    if (_pinning.contains(item.id)) return;
    setState(() => _pinning.add(item.id));
    try {
      if (_pinStore.isPinned(item.id)) {
        await _pinStore.unpin(item.id);
      } else {
        await _pinStore.pin(item.id);
      }
    } finally {
      if (mounted) setState(() => _pinning.remove(item.id));
    }
  }

  Future<void> _fetch() async {
    if (!mounted) return;
    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthAuthenticated ||
        authState.user.isPendingActivation ||
        !sl.isRegistered<CustomerApiService>()) {
      return;
    }
    final generation = ++_fetchGeneration;
    // Snapshot the request: the tab/filter/search may change
    // while this fetch is in flight.
    final incoming = _incoming;
    final filter = _filter;
    final query = _query;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await sl<CustomerApiService>().getShipments(
        status: filter?.apiValue,
        query: query,
        incoming: incoming,
      );
      if (!mounted || generation != _fetchGeneration) return;
      setState(() {
        _counts = page.counts;
        _items = page.shipments
            .map(
              (s) => HistoryShipment(
                dbId: s.id,
                id: s.trackingNumber,
                displayId: s.displayTrackingNumber,
                route: s.routeLabelFor(context.l10n.senderBranchPending),
                weightKg: s.effectiveTotalWeight,
                priceRial: s.effectiveTotalPrice,
                parcels: s.parcelsCount,
                status: ShipmentStatus.fromApi(s.status),
                phone: s.recipientPhone,
                isFavorite: s.isFavorite,
              ),
            )
            .toList();
      });
    } catch (e) {
      if (!mounted || generation != _fetchGeneration) return;
      // Exact cause in plain words; existing items stay on
      // screen, an empty list shows this error, not «empty».
      setState(() => _error = mapExceptionToFailure(e).message);
    } finally {
      if (mounted && generation == _fetchGeneration) {
        setState(() => _loading = false);
      }
    }
  }

  /// Backend counts are the truth; without them a filtered /
  /// searched list must not dress its own length as the total.
  String _countLabel(ShipmentStatus? status) {
    final backend = status == null ? _counts['all'] : _counts[status.apiValue];
    if (backend != null) return '$backend';
    if (_filter == null && _query.isEmpty) {
      return status == null
          ? '${_items.length}'
          : '${_items.where((s) => s.status == status).length}';
    }
    return '—';
  }

  Future<void> _toggleFavorite(int index) async {
    final item = _items[index];
    if (_favoriting.contains(item.dbId)) return;
    final optimistic = !item.isFavorite;
    setState(() {
      _favoriting.add(item.dbId);
      final copy = [..._items];
      copy[index] = item.copyWith(isFavorite: optimistic);
      _items = copy;
    });
    try {
      await sl<CustomerApiService>().toggleFavorite(item.dbId);
    } catch (_) {
      // Revert if server call fails.
      if (!mounted) return;
      setState(() {
        final copy = [..._items];
        copy[index] = item;
        _items = copy;
      });
    } finally {
      if (mounted) setState(() => _favoriting.remove(item.dbId));
    }
  }

  void _onNavTap(int index) {
    final external = widget.onNavTap;
    if (external != null) {
      external(index);
      return;
    }
    switch (index) {
      case 0:
        Navigator.of(context).popUntil((route) => route.isFirst);
      case 1:
        break;
      case 2:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ShipmentTrackingScreen()),
        );
      default:
        Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      // Tab root in the shell (no back); pushed standalone it
      // gets the one-row header with its back button.
      appBar: AppHeader(
        title: context.l10n.histTitle,
        showBack: widget.onNavTap == null,
      ),
      bottomNavigationBar: widget.onNavTap == null
          ? AppBottomNav(
              currentIndex: 1,
              onTap: _onNavTap,
              actionIcon: Icons.search,
              actionTooltip: context.l10n.histSearch,
              actionEnabled: !context.watch<AuthCubit>().isPendingActivation,
              onAction: focusSearch,
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.md,
                AppSpacing.page,
                0,
              ),
              child: Row(
                children: [
                  for (final incoming in const [false, true])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        end: AppSpacing.lg,
                      ),
                      child: _FilterTab(
                        label: incoming
                            ? context.l10n.histIncoming
                            : context.l10n.histSent,
                        selected: _incoming == incoming,
                        onTap: () {
                          if (_incoming == incoming) return;
                          setState(() {
                            _incoming = incoming;
                            _filter = null;
                            _items = const [];
                            _counts = const {};
                            _error = null;
                          });
                          _fetch();
                        },
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.md,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      focusNode: _searchFocus,
                      style: theme.textTheme.bodyLarge,
                      decoration: InputDecoration(
                        hintText: context.l10n.histSearch,
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.clear),
                                tooltip: 'مسح البحث',
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _query = '');
                                  _fetch();
                                },
                              ),
                      ),
                      onSubmitted: (v) {
                        _query = v.trim();
                        _fetch();
                      },
                      onChanged: (v) => setState(() => _query = v.trim()),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  InkWell(
                    onTap: _fetch,
                    borderRadius: AppRadius.borderLg,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: AppRadius.borderLg,
                      ),
                      child: const Icon(Icons.search, color: AppColors.white),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final status in <ShipmentStatus?>[
                      null,
                      ...ShipmentStatus.values,
                    ])
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          end: AppSpacing.sm,
                        ),
                        child: _FilterTab(
                          label:
                              '${status?.labelFor(context.l10n) ?? context.l10n.histAll} (${_countLabel(status)})',
                          selected: _filter == status,
                          onTap: () {
                            setState(() => _filter = status);
                            _fetch();
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _loading && _items.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null && _items.isEmpty
                  ? AppErrorView(message: _error!, onRetry: _fetch)
                  : RefreshIndicator(
                      onRefresh: _fetch,
                      child: _items.isEmpty
                          ? ListView(
                              children: [
                                SizedBox(
                                  height: 320,
                                  child: AppEmptyView(
                                    // Same package icon as the
                                    // shipments tab.
                                    iconAsset: 'assets/icons/nav/package.svg',
                                    message:
                                        _incoming &&
                                            _filter == null &&
                                            _query.isEmpty
                                        ? context.l10n.histIncomingEmpty
                                        : context.l10n.histEmpty,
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
                              itemCount: _items.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: AppSpacing.md),
                              itemBuilder: (context, i) {
                                final shipment = _items[i];
                                return _ShipmentCard(
                                  shipment: shipment,
                                  // Favorite is the sender's flag
                                  // (server rejects recipient) —
                                  // hidden on incoming cards.
                                  showFavorite: !_incoming,
                                  isFavorite: shipment.isFavorite,
                                  isPinned: _pinStore.isPinned(shipment.id),
                                  pinBusy: _pinning.contains(shipment.id),
                                  favoriteBusy: _favoriting.contains(
                                    shipment.dbId,
                                  ),
                                  onTogglePin: () => _togglePin(shipment),
                                  onToggleFavorite: () => _toggleFavorite(i),
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => ShipmentTrackingScreen(
                                        initialTrackingNumber: shipment.id,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterTab extends StatelessWidget {
  const _FilterTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.md,
          horizontal: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? AppColors.primary : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
              color: selected
                  ? AppColors.primary
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _ShipmentCard extends StatelessWidget {
  const _ShipmentCard({
    required this.shipment,
    this.showFavorite = true,
    required this.isFavorite,
    required this.isPinned,
    required this.pinBusy,
    required this.favoriteBusy,
    required this.onTogglePin,
    required this.onToggleFavorite,
    required this.onTap,
  });

  final HistoryShipment shipment;
  final bool showFavorite;
  final bool isFavorite;
  final bool isPinned;
  final bool pinBusy;
  final bool favoriteBusy;
  final VoidCallback onTogglePin;
  final VoidCallback onToggleFavorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (badgeBg, badgeFg) = shipment.status.badgeColors(theme);
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.borderXl,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Both sides flex: a long status label
                  // («في طريقها إلى فرع التسليم») beside the
                  // shipment code must ellipsize, never
                  // overflow the card on narrow screens.
                  Expanded(
                    child: Text(
                      shipment.displayId,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: AppRadius.borderPill,
                      ),
                      child: Text(
                        shipment.status.labelFor(context.l10n),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: badgeFg,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(shipment.route, style: theme.textTheme.titleSmall),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          [
                            Formatters.weightValue(shipment.weightKg) == null
                                ? context.l10n.weightPending
                                : context.l10n.weightKg(
                                    Formatters.weightValue(shipment.weightKg)!,
                                  ),
                            Formatters.priceValue(shipment.priceRial) == null
                                ? context.l10n.pricePending
                                : context.l10n.priceRial(
                                    Formatters.priceValue(shipment.priceRial)!,
                                  ),
                            if (shipment.parcels != null)
                              context.countLabel(
                                shipment.parcels!,
                                ArabicCount.parcel,
                              ),
                          ].join('  ·  '),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: pinBusy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                            color: isPinned
                                ? AppColors.primary
                                : theme.colorScheme.onSurfaceVariant,
                            size: 24,
                          ),
                    tooltip: isPinned
                        ? context.l10n.untrackShipmentAction
                        : context.l10n.trackShipmentAction,
                    onPressed: pinBusy ? null : onTogglePin,
                  ),
                  if (showFavorite)
                    IconButton(
                      icon: favoriteBusy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              isFavorite
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: isFavorite
                                  ? AppColors.primary
                                  : theme.colorScheme.onSurfaceVariant,
                              size: 26,
                            ),
                      tooltip: context.l10n.histFavorites,
                      onPressed: favoriteBusy ? null : onToggleFavorite,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

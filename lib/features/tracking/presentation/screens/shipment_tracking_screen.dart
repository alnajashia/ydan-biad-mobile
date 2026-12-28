import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/arabic_count.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../shipment_lifecycle/domain/entities/shipment_outcome.dart';
import '../../../shipment_lifecycle/presentation/screens/home_delivery_screen.dart';
import '../../../shipment_lifecycle/presentation/screens/verify_receipt_screen.dart';
import '../../../shipment_lifecycle/presentation/shipment_status_map.dart';
import '../../../shipment_history/presentation/screens/shipments_history_screen.dart';
import '../../data/pinned_tracking_store.dart';
import 'edit_shipment_screen.dart';
import 'status_guide_screen.dart';

/// شاشة «تتبع» — تعرض بيانات حقيقية فقط من
/// `GET /api/customer/shipments` و `GET /api/customer/shipments/track/{trackingNumber}`.
///
/// السلوك (TRACKING-SPEC):
/// - لا توجد أي شحنات → حالة فارغة «لا يوجد أي شحنات تتبعها حالياً».
/// - توجد شحنات ولا شيء مثبّت → آخر شحنة أُنشئت.
/// - الشحنات المثبّتة بزر «تتبع الشحنة» تظهر كبطاقات قابلة للطي
///   بترتيب التثبيت، ولكل بطاقة زر «إلغاء التتبع».
/// - فشل التحميل → رسالة خطأ مع إعادة محاولة (لا بيانات بديلة أبداً).
class ShipmentTrackingScreen extends StatefulWidget {
  const ShipmentTrackingScreen({
    super.key,
    this.onNavTap,
    this.initialTrackingNumber,
  });

  final ValueChanged<int>? onNavTap;
  final String? initialTrackingNumber;

  @override
  State<ShipmentTrackingScreen> createState() => ShipmentTrackingScreenState();
}

enum _TrackingMode { loading, empty, error, single, pinned }

class ShipmentTrackingScreenState extends State<ShipmentTrackingScreen> {
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  late final PinnedTrackingStore _pinStore =
      sl.isRegistered<PinnedTrackingStore>()
      ? sl<PinnedTrackingStore>()
      : PinnedTrackingStore();

  _TrackingMode _mode = _TrackingMode.loading;
  bool _loading = false;
  String? _searchError;
  RemoteShipment? _single;
  List<RemoteShipment> _pinnedShipments = const [];

  bool get _isDetailsView => widget.initialTrackingNumber != null;

  StreamSubscription<AuthState>? _authSub;
  bool _wasPending = false;

  @override
  void initState() {
    super.initState();
    _pinStore.pins.addListener(_onPinsChanged);
    _wasPending = context.read<AuthCubit>().isPendingActivation;
    _authSub = context.read<AuthCubit>().stream.listen((state) {
      final pending =
          state is AuthAuthenticated && state.user.isPendingActivation;
      if (_wasPending &&
          !pending &&
          state is AuthAuthenticated &&
          !_isDetailsView) {
        _load();
      }
      _wasPending = pending;
    });
    if (_isDetailsView) {
      _searchCtrl.text = widget.initialTrackingNumber!;
      _track(widget.initialTrackingNumber!);
    } else {
      _load();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _pinStore.pins.removeListener(_onPinsChanged);
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  /// Pins changed (from this screen, the history tab, anywhere):
  /// the tab reloads so it always shows the live pinned set, while a
  /// pushed details view only refreshes its pin button.
  /// Bottom-nav search action: focus the tracking field.
  void focusSearch() => _searchFocus.requestFocus();

  void _onPinsChanged() {
    if (!mounted) return;
    if (_isDetailsView) {
      setState(() {});
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _searchError = null;
    });
    await _pinStore.load();
    if (!mounted) return;
    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthAuthenticated ||
        authState.user.isPendingActivation ||
        !sl.isRegistered<CustomerApiService>()) {
      // Signed out / pending activation: nothing real to show.
      setState(() {
        _mode = _TrackingMode.empty;
        _loading = false;
      });
      return;
    }
    final api = sl<CustomerApiService>();

    // Pinned shipments first — real data per pin, in pin order.
    final pinned = <RemoteShipment>[];
    for (final number in _pinStore.pins.value) {
      try {
        pinned.add(await api.trackShipment(number));
      } catch (_) {
        // A pin that cannot be loaded right now is skipped, never
        // replaced with invented data.
      }
    }
    if (!mounted) return;
    if (pinned.isNotEmpty) {
      setState(() {
        _pinnedShipments = pinned;
        _mode = _TrackingMode.pinned;
        _loading = false;
      });
      return;
    }

    try {
      final page = await api.getShipments();
      if (!mounted) return;
      if (page.shipments.isEmpty) {
        setState(() {
          _mode = _TrackingMode.empty;
          _loading = false;
        });
        return;
      }
      final latest = await api.trackShipment(
        page.shipments.first.trackingNumber,
      );
      if (!mounted) return;
      setState(() {
        _single = latest;
        _searchCtrl.text = latest.trackingNumber;
        _mode = _TrackingMode.single;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _mode = _TrackingMode.error;
        _loading = false;
      });
    }
  }

  Future<void> _track(String trackingNumber) async {
    final code = trackingNumber.trim();
    if (code.isEmpty || _loading || !sl.isRegistered<CustomerApiService>()) {
      return;
    }
    setState(() {
      _loading = true;
      _searchError = null;
    });
    try {
      final found = await sl<CustomerApiService>().trackShipment(code);
      if (mounted) {
        setState(() {
          _single = found;
          _mode = _TrackingMode.single;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _searchError = context.l10n.trackingNotFound(code));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  final Set<String> _pinning = {};

  Future<void> _togglePin(RemoteShipment shipment) async {
    if (_pinning.contains(shipment.trackingNumber)) return;
    setState(() => _pinning.add(shipment.trackingNumber));
    try {
      if (_pinStore.isPinned(shipment.trackingNumber)) {
        await _pinStore.unpin(shipment.trackingNumber);
      } else {
        await _pinStore.pin(shipment.trackingNumber);
      }
    } finally {
      if (mounted) {
        setState(() => _pinning.remove(shipment.trackingNumber));
      }
    }
    // The pins listener reloads the tab / refreshes this view.
  }

  void _onNavTap(BuildContext context, int index) {
    final external = widget.onNavTap;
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
    final single = _mode == _TrackingMode.single ? _single : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          single != null
              ? context.l10n.trackingTitle(single.displayTrackingNumber)
              : context.l10n.trackingTabTitle,
        ),
      ),
      bottomNavigationBar: widget.onNavTap == null
          ? AppBottomNav(
              currentIndex: 2,
              onTap: (i) => _onNavTap(context, i),
              actionIcon: Icons.search,
              actionTooltip: context.l10n.trackingSearchHint,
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
                AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          focusNode: _searchFocus,
                          style: theme.textTheme.bodyLarge,
                          decoration: InputDecoration(
                            hintText: context.l10n.trackingSearchHint,
                          ),
                          onSubmitted: _track,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      InkWell(
                        onTap: _loading ? null : () => _track(_searchCtrl.text),
                        borderRadius: AppRadius.borderLg,
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: AppRadius.borderLg,
                          ),
                          child: _loading
                              ? const Padding(
                                  padding: EdgeInsets.all(14),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.search,
                                  color: AppColors.white,
                                ),
                        ),
                      ),
                    ],
                  ),
                  if (_searchError != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _searchError!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(child: _buildBody(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    switch (_mode) {
      case _TrackingMode.loading:
        return const Center(child: CircularProgressIndicator());
      case _TrackingMode.empty:
        return _EmptyState(message: context.l10n.trackingEmpty);
      case _TrackingMode.error:
        return _ErrorState(
          message: context.l10n.trackingLoadError,
          retryLabel: context.l10n.retryAction,
          onRetry: _load,
        );
      case _TrackingMode.single:
        final shipment = _single;
        if (shipment == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          child: _ShipmentDetails(
            shipment: shipment,
            headerAction: _PinActionButton(
              busy: _pinning.contains(shipment.trackingNumber),
              pinned: _pinStore.isPinned(shipment.trackingNumber),
              onPressed: () => _togglePin(shipment),
            ),
            onRefresh: () => _track(shipment.trackingNumber),
          ),
        );
      case _TrackingMode.pinned:
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          itemCount: _pinnedShipments.length,
          separatorBuilder: (context, index) =>
              const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, i) {
            final shipment = _pinnedShipments[i];
            return _PinnedShipmentCard(
              shipment: shipment,
              initiallyExpanded: i == 0,
              unpinBusy: _pinning.contains(shipment.trackingNumber),
              onUnpin: () => _togglePin(shipment),
              onRefresh: _load,
            );
          },
        );
    }
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_shipping_outlined,
              size: 64,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 64,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(retryLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _PinActionButton extends StatelessWidget {
  const _PinActionButton({
    required this.pinned,
    required this.busy,
    required this.onPressed,
  });

  final bool pinned;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    if (pinned) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: busy ? null : onPressed,
          icon: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.push_pin),
          label: Text(context.l10n.untrackShipmentAction),
        ),
      );
    }
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: busy ? null : onPressed,
        icon: busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.push_pin_outlined),
        label: Text(context.l10n.trackShipmentAction),
      ),
    );
  }
}

/// One pinned shipment as a collapsible card (drop-down), in the
/// style of the shipment-details design: header with the tracking
/// number and route, expanded body with the full details, the real
/// timeline and an «إلغاء التتبع» action.
class _PinnedShipmentCard extends StatelessWidget {
  const _PinnedShipmentCard({
    required this.shipment,
    required this.initiallyExpanded,
    required this.onUnpin,
    required this.unpinBusy,
    this.onRefresh,
  });

  final RemoteShipment shipment;
  final bool initiallyExpanded;
  final VoidCallback onUnpin;
  final bool unpinBusy;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(
          shipment.displayTrackingNumber,
          style: theme.textTheme.titleMedium,
        ),
        subtitle: Text(
          _routeLabel(context, shipment),
          style: theme.textTheme.bodySmall,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ShipmentDetails(shipment: shipment, onRefresh: onRefresh),
                const SizedBox(height: AppSpacing.lg),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: unpinBusy ? null : onUnpin,
                    icon: unpinBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.push_pin_outlined),
                    label: Text(context.l10n.untrackShipmentAction),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _routeLabel(BuildContext context, RemoteShipment shipment) {
  // No sender branch before branch receipt — never the pickup
  // address dressed up as a branch.
  final from = shipment.senderBranchName ?? context.l10n.senderBranchPending;
  final to = shipment.receiverBranchName ?? shipment.pickupBranchName ?? '—';
  return '$from ← $to';
}

/// The full tracking view of one shipment: route hero card, sender /
/// recipient / parcels / weight info, the 8-state journey timeline
/// driven by the backend status, and the customer actions allowed
/// for the current state.
class _ShipmentDetails extends StatefulWidget {
  const _ShipmentDetails({
    required this.shipment,
    this.headerAction,
    this.onRefresh,
  });

  final RemoteShipment shipment;
  final Widget? headerAction;
  final VoidCallback? onRefresh;

  @override
  State<_ShipmentDetails> createState() => _ShipmentDetailsState();
}

class _ShipmentDetailsState extends State<_ShipmentDetails> {
  /// The action currently running ('edit', 'cancel', ...): every
  /// action button disables from the first press and the pressed
  /// one shows a spinner; cleared on success, cancel and error.
  String? _busyAction;

  RemoteShipment get shipment => widget.shipment;
  Widget? get headerAction => widget.headerAction;
  VoidCallback? get onRefresh => widget.onRefresh;

  Widget _actionIcon(String action, IconData icon) => _busyAction == action
      ? const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
      : Icon(icon);

  Future<void> _runBusy(String action, Future<void> Function() fn) async {
    if (_busyAction != null) return;
    setState(() => _busyAction = action);
    try {
      await fn();
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final s = shipment;
    final journey = shipmentJourneySteps(s.status, context.l10n);
    final fromCity = s.senderBranchName ?? context.l10n.senderBranchPending;
    final toCity = s.receiverBranchName ?? s.pickupBranchName ?? '—';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // High-contrast Route Status Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.xl),
          decoration: BoxDecoration(
            color: AppColors.primary,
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
                          shipmentStatusLabel(s.status, context.l10n),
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
                  Flexible(
                    child: Text(
                      fromCity,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      color: AppColors.white.withValues(alpha: 0.9),
                      size: 24,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      toCity,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                  ),
                ],
              ),
              if (s.expectedDeliveryAt != null &&
                  s.expectedDeliveryAt!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  context.l10n.trackExpectedDelivery(
                    Formatters.arabicDateTime(s.expectedDeliveryAt),
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.white.withValues(alpha: 0.88),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (headerAction != null) ...[
          const SizedBox(height: AppSpacing.lg),
          headerAction!,
        ],
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            Expanded(
              child: _InfoCard(
                label: context.l10n.trackSender,
                value: s.pickupPerson ?? '—',
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _InfoCard(
                label: context.l10n.revRecipient,
                value: s.recipientName,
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
                // Unknown count shows «—», never a fabricated 0/1.
                value: s.parcelsCount == null
                    ? '—'
                    : context.countLabel(s.parcelsCount!, ArabicCount.parcel),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _InfoCard(
                label: context.l10n.totalWeight,
                value: Formatters.weightValue(s.effectiveTotalWeight) == null
                    ? context.l10n.weightPending
                    : context.l10n.weightKg(
                        Formatters.weightValue(s.effectiveTotalWeight)!,
                      ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _InfoCard(
                label: context.l10n.senderBranch,
                value: s.senderBranchName ?? context.l10n.senderBranchPending,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _InfoCard(
                label: context.l10n.finalPrice,
                value: Formatters.priceValue(s.effectiveTotalPrice) == null
                    ? context.l10n.pricePending
                    : context.l10n.priceRial(
                        Formatters.priceValue(s.effectiveTotalPrice)!,
                      ),
              ),
            ),
          ],
        ),
        if (s.parcels.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xxl),
          Text(
            context.l10n.trackParcelsCount,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < s.parcels.length; i++) ...[
            _InfoCard(
              label: s.parcels[i].description.trim().isEmpty
                  ? context.l10n.parcelNumber(i + 1)
                  : '${context.l10n.parcelNumber(i + 1)} — '
                        '${s.parcels[i].description.trim()}',
              // Each parcel's real weighed weight (2dp) once the
              // courier/branch weighs it; pending before that.
              value: Formatters.weightValue(s.parcels[i].weight) == null
                  ? context.l10n.weightPending
                  : context.l10n.weightKg(
                      Formatters.weightValue(s.parcels[i].weight)!,
                    ),
            ),
            if (i < s.parcels.length - 1) const SizedBox(height: AppSpacing.md),
          ],
        ],
        const SizedBox(height: AppSpacing.xxl),
        Row(
          children: [
            Expanded(
              child: Text(
                context.l10n.timelineTitle,
                style: theme.textTheme.headlineSmall,
              ),
            ),
            TextButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => StatusGuideScreen(currentStatus: s.status),
                ),
              ),
              icon: const Icon(Icons.help_outline, size: 18),
              label: Text(context.l10n.statusGuideAction),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        if (s.status == 'cancelled' || s.status == 'on_hold') ...[
          Text(
            shipmentStatusLabel(s.status, context.l10n),
            style: theme.textTheme.titleMedium?.copyWith(
              color: s.status == 'cancelled'
                  ? theme.colorScheme.error
                  : AppColors.warning,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            shipmentStatusDescription(s.status, context.l10n),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (s.status != 'cancelled')
          for (var i = 0; i < journey.length; i++)
            _TimelineEvent(
              title: journey[i].stage.labelFor(context.l10n),
              date: journey[i].note,
              state: switch (journey[i].state) {
                ShipmentJourneyStepState.done => _EventState.done,
                ShipmentJourneyStepState.current => _EventState.current,
                ShipmentJourneyStepState.pending => _EventState.pending,
              },
              isFirst: i == 0,
              isLast: i == journey.length - 1,
            ),
        if (s.trackingEvents.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xxl),
          Text(context.l10n.trackStatus, style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.lg),
          for (var i = 0; i < s.trackingEvents.length; i++)
            _TimelineEvent(
              title: s.trackingEvents[i].title,
              date: Formatters.arabicDateTime(s.trackingEvents[i].occurredAt),
              state: i == s.trackingEvents.length - 1
                  ? _EventState.current
                  : _EventState.done,
              isFirst: i == 0,
              isLast: i == s.trackingEvents.length - 1,
            ),
        ],
        const SizedBox(height: AppSpacing.xxl),
        ..._actions(context),
      ],
    );
  }

  /// Customer actions per Ahmed's 9 statuses: edit / hard-delete
  /// / cancel only while `awaiting_pickup`; reactivate on
  /// `cancelled`; home delivery at the destination branch;
  /// receipt confirmation while out for delivery.
  List<Widget> _actions(BuildContext context) {
    final s = shipment;
    final l10n = context.l10n;
    if (shipmentIsWithCustomer(s.status)) {
      return [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busyAction != null
                    ? null
                    : () => _runBusy('edit', () async {
                        final changed = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => EditShipmentScreen(shipment: s),
                          ),
                        );
                        if (changed == true) onRefresh?.call();
                      }),
                icon: _actionIcon('edit', Icons.edit_outlined),
                label: Text(l10n.shipmentEditAction),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busyAction != null
                    ? null
                    : () => _confirmAndRun(
                        context,
                        action: 'cancel',
                        title: l10n.shipmentCancelConfirmTitle,
                        body: l10n.shipmentCancelConfirmBody,
                        confirmLabel: l10n.shipmentCancelAction,
                        successMessage: l10n.shipmentCancelledMsg,
                        run: (api) async => api.cancelShipment(s.id),
                      ),
                icon: _actionIcon('cancel', Icons.cancel_outlined),
                label: Text(l10n.shipmentCancelAction),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _busyAction != null
                ? null
                : () => _confirmAndRun(
                    context,
                    action: 'delete',
                    title: l10n.shipmentDeleteConfirmTitle,
                    body: l10n.shipmentDeleteConfirmBody,
                    confirmLabel: l10n.shipmentDeleteAction,
                    successMessage: l10n.shipmentDeletedMsg,
                    destructive: true,
                    run: (api) async => api.deleteShipment(s.id),
                  ),
            icon: _actionIcon('delete', Icons.delete_outline),
            label: Text(l10n.shipmentDeleteAction),
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
          ),
        ),
      ];
    }
    if (shipmentIsCancelled(s.status)) {
      return [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _busyAction != null
                ? null
                : () => _confirmAndRun(
                    context,
                    action: 'reactivate',
                    title: l10n.shipmentReactivateConfirmTitle,
                    body: l10n.shipmentReactivateConfirmBody,
                    confirmLabel: l10n.shipmentReactivateAction,
                    successMessage: l10n.shipmentReactivatedMsg,
                    run: (api) async => api.uncancelShipment(s.id),
                  ),
            icon: _actionIcon('reactivate', Icons.restart_alt),
            label: Text(l10n.shipmentReactivateAction),
          ),
        ),
      ];
    }
    if (shipmentIsAtDestinationBranch(s.status)) {
      if (s.homeDeliveryRequestedAt != null) {
        return [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _busyAction != null
                  ? null
                  : () => _runBusy('cancelHomeDelivery', () async {
                      if (!sl.isRegistered<CustomerApiService>()) return;
                      try {
                        await sl<CustomerApiService>().cancelHomeDelivery(s.id);
                        if (context.mounted) {
                          context.showSnackBar(l10n.homeDeliveryCancelledMsg);
                        }
                        onRefresh?.call();
                      } catch (e) {
                        if (context.mounted) {
                          context.showSnackBar(
                            mapExceptionToFailure(e).message,
                          );
                        }
                      }
                    }),
              icon: _actionIcon('cancelHomeDelivery', Icons.cancel_outlined),
              label: Text(l10n.homeDeliveryCancel),
            ),
          ),
        ];
      }
      return [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _busyAction != null
                ? null
                : () => _runBusy('homeDelivery', () async {
                    final changed = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => HomeDeliveryScreen(shipment: s),
                      ),
                    );
                    if (changed == true) onRefresh?.call();
                  }),
            icon: _actionIcon('homeDelivery', Icons.home_outlined),
            label: Text(l10n.homeDeliveryTitle),
          ),
        ),
      ];
    }
    if (s.status == 'out_for_delivery') {
      return [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _busyAction != null
                ? null
                : () => _runBusy('verifyReceipt', () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => VerifyReceiptScreen(
                          outcome: ShipmentOutcome(
                            shipmentId: s.id,
                            trackingNumber: s.trackingNumber,
                            parcelsCount: s.parcelsCount,
                            totalWeightKg: s.effectiveTotalWeight,
                            finalPriceRial: s.effectiveTotalPrice,
                            branchConfirmationCode: '',
                          ),
                        ),
                      ),
                    );
                  }),
            icon: _actionIcon('verifyReceipt', Icons.verified_outlined),
            label: Text(l10n.verifyReceiptTitle),
          ),
        ),
      ];
    }
    return const [];
  }

  /// Confirmation dialog, then the real API call; the details
  /// view refreshes on success so the new status shows at once.
  Future<void> _confirmAndRun(
    BuildContext context, {
    required String action,
    required String title,
    required String body,
    required String confirmLabel,
    required String successMessage,
    required Future<void> Function(CustomerApiService api) run,
    bool destructive = false,
  }) async {
    if (_busyAction != null) return;
    setState(() => _busyAction = action);
    try {
      await _confirmAndRunInner(
        context,
        title: title,
        body: body,
        confirmLabel: confirmLabel,
        successMessage: successMessage,
        run: run,
        destructive: destructive,
      );
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Future<void> _confirmAndRunInner(
    BuildContext context, {
    required String title,
    required String body,
    required String confirmLabel,
    required String successMessage,
    required Future<void> Function(CustomerApiService api) run,
    bool destructive = false,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: Theme.of(dialogContext).colorScheme.error,
                  )
                : null,
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    if (!sl.isRegistered<CustomerApiService>()) return;
    try {
      await run(sl<CustomerApiService>());
      if (context.mounted) context.showSnackBar(successMessage);
      onRefresh?.call();
    } catch (e) {
      if (context.mounted) {
        context.showSnackBar(mapExceptionToFailure(e).message);
      }
    }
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

class _TimelineEvent extends StatelessWidget {
  const _TimelineEvent({
    required this.title,
    required this.date,
    required this.state,
    this.isFirst = false,
    this.isLast = false,
  });

  final String title;

  /// Shown under the title when present (event time, or the
  /// «awaiting» note on a journey step); omitted when null.
  final String? date;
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
                  if (date != null && date!.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(date!, style: theme.textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

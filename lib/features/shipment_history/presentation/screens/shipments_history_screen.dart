import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../tracking/presentation/screens/shipment_tracking_screen.dart';

/// حالة الشحنة كما تظهر في سجل الشحنات.
enum ShipmentStatus {
  inTransit('في الطريق'),
  atBranch('في الفرع'),
  delivered('مسلمة');

  const ShipmentStatus(this.label);
  final String label;

  String labelFor(AppLocalizations l10n) => switch (this) {
    ShipmentStatus.inTransit => l10n.statusOnTheWay,
    ShipmentStatus.atBranch => l10n.homeStatAtBranch,
    ShipmentStatus.delivered => l10n.histDelivered,
  };
}

/// شحنة واحدة في السجل (بيانات عينة من التصميم حتى يُبنى API للشحنات).
class HistoryShipment {
  const HistoryShipment({
    required this.id,
    required this.route,
    required this.weightKg,
    required this.parcels,
    required this.status,
    this.phone = '',
  });

  final String id;
  final String route;
  final double weightKg;
  final int parcels;
  final ShipmentStatus status;
  final String phone;
}

const List<HistoryShipment> _sampleShipments = [
  HistoryShipment(
    id: '1250',
    route: 'فرع تعز - فرع المدينة',
    weightKg: 8,
    parcels: 3,
    status: ShipmentStatus.inTransit,
    phone: '771234567',
  ),
  HistoryShipment(
    id: '1250',
    route: 'فرع صنعاء - فرع تعز المدينة',
    weightKg: 8,
    parcels: 3,
    status: ShipmentStatus.inTransit,
    phone: '773456781',
  ),
  HistoryShipment(
    id: '1244',
    route: 'فرع عدن - فرع تعز',
    weightKg: 5.5,
    parcels: 2,
    status: ShipmentStatus.atBranch,
  ),
  HistoryShipment(
    id: '1239',
    route: 'فرع صنعاء - فرع إب',
    weightKg: 12,
    parcels: 5,
    status: ShipmentStatus.atBranch,
  ),
  HistoryShipment(
    id: '1231',
    route: 'فرع تعز - فرع صنعاء',
    weightKg: 3,
    parcels: 1,
    status: ShipmentStatus.atBranch,
  ),
  HistoryShipment(
    id: '1220',
    route: 'فرع الحديدة - فرع تعز',
    weightKg: 7.25,
    parcels: 4,
    status: ShipmentStatus.delivered,
  ),
  HistoryShipment(
    id: '1215',
    route: 'فرع تعز - فرع عدن',
    weightKg: 2,
    parcels: 1,
    status: ShipmentStatus.delivered,
  ),
  HistoryShipment(
    id: '1209',
    route: 'فرع مأرب - فرع صنعاء',
    weightKg: 9,
    parcels: 6,
    status: ShipmentStatus.delivered,
  ),
  HistoryShipment(
    id: '1198',
    route: 'فرع تعز - فرع ذمار',
    weightKg: 4.5,
    parcels: 2,
    status: ShipmentStatus.delivered,
  ),
];

/// شاشة «سجل الشحنات»: بحث برقم الطلب أو الهاتف، تبويبات حالة بعدّادات،
/// وبطاقات شحنات بنجمة مفضلة.
class ShipmentsHistoryScreen extends StatefulWidget {
  const ShipmentsHistoryScreen({super.key, this.onNavTap});

  final ValueChanged<int>? onNavTap;

  @override
  State<ShipmentsHistoryScreen> createState() => _ShipmentsHistoryScreenState();
}

class _ShipmentsHistoryScreenState extends State<ShipmentsHistoryScreen> {
  String _query = '';
  ShipmentStatus? _filter;
  final Set<int> _favorites = {1};

  List<HistoryShipment> get _visible => _sampleShipments
      .where(
        (s) =>
            (_filter == null || s.status == _filter) &&
            (_query.isEmpty ||
                s.id.contains(_query) ||
                s.phone.contains(_query)),
      )
      .toList();

  int _count(ShipmentStatus? status) => status == null
      ? _sampleShipments.length
      : _sampleShipments.where((s) => s.status == status).length;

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
      appBar: AppBar(title: Text(context.l10n.histTitle)),
      bottomNavigationBar: widget.onNavTap == null
          ? AppBottomNav(currentIndex: 1, onTap: _onNavTap)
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
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      style: theme.textTheme.bodyLarge,
                      decoration: InputDecoration(
                        hintText: context.l10n.histSearch,
                      ),
                      keyboardType: TextInputType.phone,
                      onChanged: (v) => setState(() => _query = v.trim()),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: AppRadius.borderLg,
                    ),
                    child: const Icon(Icons.search, color: AppColors.white),
                  ),
                ],
              ),
            ),
            // Status filter tabs with counts
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: Row(
                children: [
                  for (final status in <ShipmentStatus?>[
                    null,
                    ...ShipmentStatus.values,
                  ])
                    Expanded(
                      child: _FilterTab(
                        label:
                            '${status?.labelFor(context.l10n) ?? context.l10n.histAll} (${_count(status)})',
                        selected: _filter == status,
                        onTap: () => setState(() => _filter = status),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _visible.isEmpty
                  ? Center(
                      child: Text(
                        context.l10n.histEmpty,
                        style: theme.textTheme.bodyLarge,
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.page,
                        AppSpacing.lg,
                        AppSpacing.page,
                        AppSpacing.xxl,
                      ),
                      itemCount: _visible.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, i) {
                        final shipment = _visible[i];
                        final sampleIndex = _sampleShipments.indexOf(shipment);
                        return _ShipmentCard(
                          shipment: shipment,
                          isFavorite: _favorites.contains(sampleIndex),
                          onToggleFavorite: () => setState(() {
                            if (!_favorites.remove(sampleIndex)) {
                              _favorites.add(sampleIndex);
                            }
                          }),
                        );
                      },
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
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  final HistoryShipment shipment;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final isDark = brightness == Brightness.dark;
    final (badgeBg, badgeFg) = switch (shipment.status) {
      ShipmentStatus.inTransit => (
        AppColors.infoTint(brightness),
        isDark ? AppColors.infoLight : AppColors.info,
      ),
      ShipmentStatus.atBranch => (
        AppColors.warningTint(brightness),
        isDark ? AppColors.warningLight : AppColors.warning,
      ),
      ShipmentStatus.delivered => (
        AppColors.successTint(brightness),
        isDark ? AppColors.successLight : AppColors.success,
      ),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('#${shipment.id}', style: theme.textTheme.titleLarge),
                const Spacer(),
                Container(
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
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: badgeFg,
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
                        '${context.l10n.weightKg('${shipment.weightKg}')}  ·  ${context.l10n.parcelsCountLabel(shipment.parcels)}',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: isFavorite
                        ? AppColors.primary
                        : theme.colorScheme.onSurfaceVariant,
                    size: 26,
                  ),
                  tooltip: context.l10n.histFavorites,
                  onPressed: onToggleFavorite,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

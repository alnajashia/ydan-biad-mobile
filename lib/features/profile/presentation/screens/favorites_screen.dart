import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_back_button.dart';

/// «إدارة المفضلة» — the customer's favorite shipments
/// (heart-marked in My Shipments), with removal.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<RemoteShipment>? _items;
  String? _error;
  final Set<int> _busy = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final page = await sl<CustomerApiService>().getShipments(
        favoritesOnly: true,
      );
      if (mounted) {
        setState(() {
          _items = page.shipments;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = context.l10n.loadErrorRetry);
    }
  }

  Future<void> _remove(RemoteShipment shipment) async {
    if (_busy.contains(shipment.id)) return;
    setState(() => _busy.add(shipment.id));
    try {
      await sl<CustomerApiService>().toggleFavorite(shipment.id);
      if (mounted) {
        setState(
          () => _items = _items?.where((s) => s.id != shipment.id).toList(),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.loadErrorRetry)));
      }
    } finally {
      if (mounted) setState(() => _busy.remove(shipment.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(l10n.favoritesTitle),
      ),
      body: _error != null
          ? Center(child: Text(_error!))
          : _items == null
          ? const Center(child: CircularProgressIndicator())
          : _items!.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.favorite_border,
                      size: 48,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      l10n.favoritesEmpty,
                      textAlign: TextAlign.center,
                      style: context.textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.page),
              itemCount: _items!.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, i) {
                final s = _items![i];
                return Container(
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: context.theme.dividerColor),
                  ),
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.trackingNumber,
                              style: context.textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              '${s.recipientName} · ${s.statusLabel ?? s.status}',
                              style: context.textTheme.bodyMedium?.copyWith(
                                color: context.colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.favoritesRemove,
                        onPressed: _busy.contains(s.id)
                            ? null
                            : () => _remove(s),
                        icon: _busy.contains(s.id)
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.favorite,
                                color: AppColors.primary,
                              ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

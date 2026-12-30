import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/copyable_code_row.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../tracking/presentation/screens/shipment_tracking_screen.dart';
import '../../domain/entities/app_notification.dart';
import '../../../../core/widgets/app_back_button.dart';

/// «الإشعارات» — always available, including while the account
/// is pending activation; opening/refreshing it also re-reads
/// the profile so an activation notice unlocks the shell.
/// Real data only, from
/// `GET /api/customer/notifications`, with the last successful
/// fetch cached on-device (spec §3.1) and served when the live
/// call fails. No sample data anywhere.
enum _NotifFilter { all, lastDay, lastWeek, lastMonth, unread }

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.notifications = const []});

  final List<AppNotification> notifications;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _query = '';
  _NotifFilter _filter = _NotifFilter.all;
  bool _loading = false;
  bool _markingAll = false;
  final Set<int> _markingRead = {};
  String? _error;
  late List<AppNotification> _items = widget.notifications;

  @override
  void initState() {
    super.initState();
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthCubit>().refreshProfile();
    });
  }

  bool _loadInFlight = false;

  Future<void> _load() async {
    if (_loadInFlight) return;
    _loadInFlight = true;
    try {
      await _loadInner();
    } finally {
      _loadInFlight = false;
    }
  }

  Future<void> _loadInner() async {
    if (!sl.isRegistered<CustomerApiService>()) {
      setState(() => _error = context.l10n.loadErrorRetry);
      return;
    }
    final api = sl<CustomerApiService>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final fetched = await api.getNotifications(query: _query);
      if (mounted) {
        setState(() {
          _items = fetched;
        });
      }
    } catch (_) {
      // Offline: serve the cached copy when there is one.
      final cached = await api.getCachedNotifications();
      if (!mounted) return;
      setState(() {
        _items = cached;
        if (cached.isEmpty) _error = context.l10n.loadErrorRetry;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool get _hasUnread => _items.any((n) => !n.isRead);

  Future<void> _markRead(AppNotification notification) async {
    if (notification.isRead ||
        _markingAll ||
        _markingRead.contains(notification.id) ||
        !sl.isRegistered<CustomerApiService>()) {
      return;
    }
    setState(() => _markingRead.add(notification.id));
    try {
      await sl<CustomerApiService>().markNotificationRead(notification.id);
      await _load();
    } catch (e) {
      if (mounted) context.showSnackBar(mapExceptionToFailure(e).message);
    } finally {
      if (mounted) setState(() => _markingRead.remove(notification.id));
    }
  }

  Future<void> _markAllRead() async {
    if (!_hasUnread || _markingAll || !sl.isRegistered<CustomerApiService>()) {
      return;
    }
    setState(() => _markingAll = true);
    try {
      await sl<CustomerApiService>().markAllNotificationsRead();
      await _load();
    } catch (e) {
      if (mounted) context.showSnackBar(mapExceptionToFailure(e).message);
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  /// Shipment notification: mark read and open the shipment
  /// details (Ahmed, 2026-12-30). Other notifications just
  /// mark read.
  Future<void> _open(AppNotification notification) async {
    final tracking = notification.shipmentTrackingNumber;
    if (tracking == null || tracking.isEmpty) {
      await _markRead(notification);
      return;
    }
    if (!notification.isRead) {
      // Fire and forget: navigation never waits on the mark.
      _markRead(notification);
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ShipmentTrackingScreen(initialTrackingNumber: tracking),
      ),
    );
    if (mounted) await _load();
  }

  List<AppNotification> get _visible {
    final q = _query.trim();
    final now = DateTime.now();
    bool inPeriod(AppNotification n) => switch (_filter) {
      _NotifFilter.all => true,
      _NotifFilter.unread => !n.isRead,
      _NotifFilter.lastDay =>
        n.createdAt != null &&
            n.createdAt!.isAfter(now.subtract(const Duration(days: 1))),
      _NotifFilter.lastWeek =>
        n.createdAt != null &&
            n.createdAt!.isAfter(now.subtract(const Duration(days: 7))),
      _NotifFilter.lastMonth =>
        n.createdAt != null &&
            n.createdAt!.isAfter(now.subtract(const Duration(days: 30))),
    };
    return _items
        .where(
          (n) =>
              !n.isInternalCustody &&
              inPeriod(n) &&
              (q.isEmpty || n.title.contains(q) || n.body.contains(q)),
        )
        .toList();
  }

  Future<void> _pickFilter() async {
    final l10n = context.l10n;
    final options = <(_NotifFilter, String)>[
      (_NotifFilter.all, l10n.filterAll),
      (_NotifFilter.lastDay, l10n.filterLastDay),
      (_NotifFilter.lastWeek, l10n.filterLastWeek),
      (_NotifFilter.lastMonth, l10n.filterLastMonth),
      (_NotifFilter.unread, l10n.filterUnread),
    ];
    final picked = await showModalBottomSheet<_NotifFilter>(
      context: context,
      elevation: 0,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
      ),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.notifFilter,
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                for (final (value, label) in options)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(label),
                    trailing: _filter == value
                        ? const Icon(Icons.check, color: AppColors.primary)
                        : null,
                    onTap: () => Navigator.of(sheetContext).pop(value),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (picked != null && mounted) setState(() => _filter = picked);
  }

  Widget _iconAction({
    required Widget icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        shape: BoxShape.circle,
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: IconButton(
        icon: icon,
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        onPressed: onPressed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(context.l10n.notifTitle),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          child: Column(
            children: [
              // One controls row (Ahmed, 2026-12-30, supersedes
              // the two-row header): smaller search on the
              // right, refresh + mark-all icons (no text) on
              // the left, filter icon inside the search field.
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: TextField(
                        style: theme.textTheme.bodyMedium,
                        onChanged: (v) => setState(() => _query = v),
                        onSubmitted: (_) => _load(),
                        decoration: InputDecoration(
                          hintText: context.l10n.notifSearch,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              Icons.filter_list,
                              size: 21,
                              color: _filter == _NotifFilter.all
                                  ? theme.colorScheme.onSurfaceVariant
                                  : AppColors.primary,
                            ),
                            tooltip: context.l10n.notifFilter,
                            onPressed: _pickFilter,
                          ),
                          prefixIcon: Padding(
                            padding: const EdgeInsets.all(7),
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: AppRadius.borderSm,
                              ),
                              child: const Icon(
                                Icons.search,
                                color: AppColors.white,
                                size: 17,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _iconAction(
                    icon: const Icon(Icons.refresh, size: 21),
                    tooltip: context.l10n.refreshAction,
                    onPressed: _loading
                        ? null
                        : () async {
                            await context.read<AuthCubit>().refreshProfile();
                            await _load();
                          },
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _iconAction(
                    icon: _markingAll
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.done_all, size: 21),
                    tooltip: context.l10n.markAllRead,
                    onPressed: _hasUnread && !_markingAll ? _markAllRead : null,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              Expanded(
                child: _loading && _items.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null && _items.isEmpty
                    ? AppErrorView(message: _error!, onRetry: _load)
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: _visible.isEmpty
                            ? ListView(
                                children: [
                                  SizedBox(
                                    height: 260,
                                    child: AppEmptyView(
                                      message: context.l10n.notifEmpty,
                                    ),
                                  ),
                                ],
                              )
                            : ListView.separated(
                                itemCount: _visible.length,
                                separatorBuilder: (context, index) =>
                                    const SizedBox(height: AppSpacing.md),
                                itemBuilder: (context, i) => _NotificationCard(
                                  notification: _visible[i],
                                  busy:
                                      _markingAll ||
                                      _markingRead.contains(_visible[i].id),
                                  onTap: () => _open(_visible[i]),
                                  onMarkRead: () => _markRead(_visible[i]),
                                ),
                              ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.notification,
    required this.busy,
    required this.onTap,
    required this.onMarkRead,
  });

  final AppNotification notification;
  final bool busy;
  final VoidCallback onTap;
  final VoidCallback onMarkRead;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: busy ? null : onTap,
        borderRadius: AppRadius.borderXl,
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.primaryTint(theme.brightness),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.move_to_inbox_outlined,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notification.title,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(notification.body, style: theme.textTheme.bodyMedium),
                    for (final c in notification.codes) ...[
                      const SizedBox(height: AppSpacing.sm),
                      CopyableCodeRow(label: c.label, code: c.code),
                    ],
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      notification.timeLabel,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (notification.shipmentTrackingNumber != null &&
                  notification.shipmentTrackingNumber!.isNotEmpty)
                Icon(
                  Icons.chevron_right,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              if (!notification.isRead)
                IconButton(
                  icon: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check),
                  tooltip: 'تعليم كمقروء',
                  color: AppColors.primary,
                  visualDensity: VisualDensity.compact,
                  onPressed: busy ? null : onMarkRead,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

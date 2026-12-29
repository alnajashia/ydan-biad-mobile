import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../domain/entities/app_notification.dart';
import '../../../../core/widgets/app_back_button.dart';

/// «الإشعارات» — always available, including while the account
/// is pending activation; opening/refreshing it also re-reads
/// the profile so an activation notice unlocks the shell.
/// Real data only, from
/// `GET /api/customer/notifications`, with the last successful
/// fetch cached on-device (spec §3.1) and served when the live
/// call fails. No sample data anywhere.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.notifications = const []});

  final List<AppNotification> notifications;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _query = '';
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

  List<AppNotification> get _visible {
    final q = _query.trim();
    if (q.isEmpty) return _items;
    return _items
        .where((n) => n.title.contains(q) || n.body.contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(context.l10n.notifTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'تحديث',
                  onPressed: _loading
                      ? null
                      : () async {
                          await context.read<AuthCubit>().refreshProfile();
                          await _load();
                        },
                ),
                TextButton.icon(
                  onPressed: _hasUnread && !_markingAll ? _markAllRead : null,
                  icon: _markingAll
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.done_all),
                  label: Text(context.l10n.markAllRead),
                ),
              ],
            ),
          ),
        ),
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
              TextField(
                style: theme.textTheme.bodyLarge,
                onChanged: (v) => setState(() => _query = v),
                onSubmitted: (_) => _load(),
                decoration: InputDecoration(
                  hintText: context.l10n.notifSearch,
                  suffixIcon: const Icon(Icons.filter_list),
                  prefixIcon: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: AppRadius.borderSm,
                      ),
                      child: const Icon(
                        Icons.search,
                        color: AppColors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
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
                                  onTap: () => _markRead(_visible[i]),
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
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      notification.timeLabel,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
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

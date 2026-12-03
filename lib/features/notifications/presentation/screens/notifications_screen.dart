import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_states.dart';
import '../../domain/entities/app_notification.dart';

/// «الإشعارات» — مرتبطة بمسار `GET /api/customer/notifications`.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    this.notifications = sampleNotifications,
  });

  final List<AppNotification> notifications;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _query = '';
  bool _loading = false;
  late List<AppNotification> _items = widget.notifications;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!sl.isRegistered<CustomerApiService>()) return;
    setState(() => _loading = true);
    try {
      final fetched = await sl<CustomerApiService>().getNotifications(
        query: _query,
      );
      if (mounted) setState(() => _items = fetched);
    } catch (_) {
      // Keep fallback items if offline.
    } finally {
      if (mounted) setState(() => _loading = false);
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
      appBar: AppBar(title: Text(context.l10n.notifTitle)),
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
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: _visible.isEmpty
                            ? AppEmptyView(message: context.l10n.notifEmpty)
                            : ListView.separated(
                                itemCount: _visible.length,
                                separatorBuilder: (context, index) =>
                                    const SizedBox(height: AppSpacing.md),
                                itemBuilder: (context, i) => _NotificationCard(
                                  notification: _visible[i],
                                  onTap: () async {
                                    if (!_visible[i].isRead &&
                                        sl.isRegistered<CustomerApiService>()) {
                                      await sl<CustomerApiService>()
                                          .markNotificationRead(_visible[i].id);
                                      _load();
                                    }
                                  },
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
  const _NotificationCard({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: onTap,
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
            ],
          ),
        ),
      ),
    );
  }
}

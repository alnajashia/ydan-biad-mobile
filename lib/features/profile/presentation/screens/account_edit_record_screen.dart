import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../auth/domain/entities/app_user.dart';
import 'account_edit_request_screen.dart';

/// «حالة طلب التعديل» record (Ahmed, 2026-12-31): tapping the
/// card shows his request itself — status, date, and every
/// changed field old → new (e.g. ذكر ← أنثى), from the backend
/// snapshot in `GET /customer/account-edit-requests/mine`.
class AccountEditRecordScreen extends StatefulWidget {
  const AccountEditRecordScreen({super.key, required this.user, this.request});

  final AppUser user;

  /// Already-loaded request from the profile card; when null the
  /// screen loads it itself.
  final AccountEditRequest? request;

  @override
  State<AccountEditRecordScreen> createState() =>
      _AccountEditRecordScreenState();
}

class _AccountEditRecordScreenState extends State<AccountEditRecordScreen> {
  AccountEditRequest? _request;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _request = widget.request;
    if (_request != null) {
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final request = await sl<CustomerApiService>().getMyAccountEditRequest();
      if (!mounted) return;
      setState(() {
        _request = request;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _openForm() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AccountEditRequestScreen(user: widget.user),
      ),
    );
    if (!mounted) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    await _load();
  }

  String _statusText(BuildContext context, AccountEditRequest request) {
    final l10n = context.l10n;
    if (request.isApproved) return l10n.accountEditRequestApproved;
    if (request.isRejected) return l10n.accountEditRequestRejected;
    return l10n.accountEditRequestPending;
  }

  Color _statusColor(AccountEditRequest request) {
    if (request.isApproved) return AppColors.secondary;
    if (request.isRejected) return AppColors.error;
    return AppColors.primary;
  }

  static String _date(DateTime? value) {
    if (value == null) return '—';
    final local = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)}';
  }

  String _displayValue(
    BuildContext context,
    AccountEditChange change,
    bool old,
  ) {
    final l10n = context.l10n;
    final name = old ? change.oldName : change.newName;
    if (name != null) return name;
    final value = old ? change.oldValue : change.newValue;
    if (value == null) return '—';
    return switch ((change.field, value)) {
      ('gender', 'male') => l10n.genderMale,
      ('gender', 'female') => l10n.genderFemale,
      ('identity_type', 'national_id') => l10n.identityNationalId,
      ('identity_type', 'passport') => l10n.identityPassport,
      _ => value,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final request = _request;
    return Scaffold(
      appBar: AppHeader(title: l10n.accountEditStatus),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.page),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_failed)
                      Text(
                        l10n.accountEditLoadFailed,
                        style: context.textTheme.bodyLarge?.copyWith(
                          color: AppColors.error,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    else if (request == null)
                      Text(
                        l10n.accountEditNoRequest,
                        style: context.textTheme.bodyLarge,
                      )
                    else
                      // The record inside a card, same card as
                      // personal info (Ahmed, 2026-12-31).
                      Container(
                        decoration: BoxDecoration(
                          color: context.theme.brightness == Brightness.dark
                              ? AppColors.surfaceDark
                              : context.colors.surface,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: context.theme.brightness == Brightness.dark
                                ? AppColors.surfaceMutedDark
                                : context.theme.dividerColor,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            AppSpacing.sm,
                            AppSpacing.lg,
                            AppSpacing.lg,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _row(
                                context,
                                l10n.accountEditStatus,
                                _statusText(context, request),
                                valueColor: _statusColor(request),
                              ),
                              _row(
                                context,
                                l10n.accountEditRequestDate,
                                _date(request.createdAt),
                              ),
                              if (request.reviewedAt != null)
                                _row(
                                  context,
                                  l10n.accountEditReviewedDate,
                                  _date(request.reviewedAt),
                                ),
                              if (request.isRejected &&
                                  request.rejectionReason != null)
                                _row(
                                  context,
                                  l10n.accountEditRejectionReason,
                                  request.rejectionReason!,
                                  valueColor: AppColors.error,
                                ),
                              const SizedBox(height: AppSpacing.md),
                              for (final change in request.changes)
                                _changeRow(context, change),
                            ],
                          ),
                        ),
                      ),
                    if (request == null || !request.isPending) ...[
                      const SizedBox(height: AppSpacing.xl),
                      AppButton(
                        label: l10n.accountEditNewRequest,
                        onPressed: _openForm,
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  /// One changed field: old value, arrow, new value — the
  /// arrow is an icon because Almarai has no ← glyph.
  Widget _changeRow(BuildContext context, AccountEditChange change) {
    final style = context.textTheme.bodyLarge?.copyWith(
      fontWeight: FontWeight.w700,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              change.labelAr ?? change.field,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              children: [
                Text(_displayValue(context, change, true), style: style),
                const Icon(
                  Icons.arrow_forward,
                  size: 18,
                  color: AppColors.primary,
                ),
                Text(_displayValue(context, change, false), style: style),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: context.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

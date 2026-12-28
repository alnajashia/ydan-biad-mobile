import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/services/reference_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/arabic_count.dart';
import '../../../../core/widgets/app_back_button.dart';

/// «فروعنا» — its own screen (Ahmed, 2026-12-28), separate
/// from «أرسل بلاغاً أو اقتراحاً»: the active branches from
/// the server with city, district, street address and phone
/// when recorded, plus search. Nothing is invented: a branch
/// without a recorded address or phone simply shows no such
/// row.
class BranchesScreen extends StatefulWidget {
  const BranchesScreen({super.key});

  @override
  State<BranchesScreen> createState() => _BranchesScreenState();
}

class _BranchesScreenState extends State<BranchesScreen> {
  final _search = TextEditingController();
  List<ReferenceBranch>? _branches;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final branches = await sl<CustomerApiService>().getBranches();
      if (mounted) setState(() => _branches = branches);
    } catch (_) {
      if (mounted) setState(() => _branches = const []);
    }
  }

  List<ReferenceBranch> get _visible {
    final all = _branches ?? const <ReferenceBranch>[];
    final q = _query.trim();
    if (q.isEmpty) return all;
    bool hit(String? value) => value != null && value.contains(q);
    return all
        .where(
          (b) =>
              hit(b.name) ||
              hit(b.cityName) ||
              hit(b.districtName) ||
              hit(b.addressDetails) ||
              hit(b.phone),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final visible = _visible;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(l10n.settingsBranches),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          TextField(
            controller: _search,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: l10n.branchesSearchHint,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() {
                        _search.clear();
                        _query = '';
                      }),
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (_branches == null)
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.xxl),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_branches!.isEmpty)
            Text(
              l10n.supportBranchesEmpty,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            )
          else ...[
            Text(
              context.countLabel(visible.length, ArabicCount.branch),
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (visible.isEmpty)
              Text(
                l10n.branchesNoResults,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              )
            else
              for (final branch in visible) ...[
                _BranchCard(branch: branch),
                const SizedBox(height: AppSpacing.md),
              ],
          ],
        ],
      ),
    );
  }
}

class _BranchCard extends StatelessWidget {
  const _BranchCard({required this.branch});

  final ReferenceBranch branch;

  @override
  Widget build(BuildContext context) {
    final place = [
      branch.cityName,
      branch.districtName,
    ].whereType<String>().where((s) => s.trim().isNotEmpty).join(' - ');
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.theme.dividerColor),
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.storefront_outlined, color: AppColors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(branch.name, style: context.textTheme.titleMedium),
                if (place.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  _detailRow(context, Icons.location_city_outlined, place),
                ],
                if (branch.addressDetails != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  _detailRow(
                    context,
                    Icons.place_outlined,
                    branch.addressDetails!,
                  ),
                ],
                if (branch.phone != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  _detailRow(
                    context,
                    Icons.phone_outlined,
                    branch.phone!,
                    ltr: true,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
    BuildContext context,
    IconData icon,
    String text, {
    bool ltr = false,
  }) {
    final style = context.textTheme.bodyMedium?.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: context.colors.onSurfaceVariant),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: ltr
              ? Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(text, style: style),
                  ),
                )
              : Text(text, style: style),
        ),
      ],
    );
  }
}

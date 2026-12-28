import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_back_button.dart';

/// «إدارة الاقتراحات» — send a suggestion or a problem
/// report to the admin and see what was sent and whether
/// the team has read it.
class SuggestionsScreen extends StatefulWidget {
  const SuggestionsScreen({super.key, this.initialCategory = 'suggestion'});

  final String initialCategory;

  @override
  State<SuggestionsScreen> createState() => _SuggestionsScreenState();
}

class _SuggestionsScreenState extends State<SuggestionsScreen> {
  final _controller = TextEditingController();
  late String _category = widget.initialCategory;
  bool _sending = false;
  List<CustomerSuggestion> _mine = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final mine = await sl<CustomerApiService>().getMySuggestions();
      if (mounted) setState(() => _mine = mine);
    } catch (_) {}
  }

  Future<void> _send() async {
    final message = _controller.text.trim();
    if (message.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final sent = await sl<CustomerApiService>().submitSuggestion(
        category: _category,
        message: message,
      );
      if (!mounted) return;
      _controller.clear();
      setState(() => _mine = [sent, ..._mine]);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.suggestionSent)));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.loadErrorRetry)));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canSend = _controller.text.trim().isNotEmpty && !_sending;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(l10n.suggestionsTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          SegmentedButton<String>(
            segments: [
              ButtonSegment(
                value: 'suggestion',
                icon: const Icon(Icons.lightbulb_outline),
                label: Text(l10n.suggestionCategorySuggestion),
              ),
              ButtonSegment(
                value: 'report',
                icon: const Icon(Icons.report_problem_outlined),
                label: Text(l10n.suggestionCategoryReport),
              ),
            ],
            selected: {_category},
            onSelectionChanged: (s) => setState(() => _category = s.first),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _controller,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: l10n.suggestionMessage,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: canSend ? _send : null,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.borderPill,
              ),
            ),
            child: _sending
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(l10n.suggestionSend),
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text(l10n.suggestionsMine, style: context.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          if (_mine.isEmpty)
            Text(
              l10n.suggestionsEmpty,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            )
          else
            for (final item in _mine) ...[
              Container(
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: context.theme.dividerColor),
                ),
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          item.category == 'report'
                              ? Icons.report_problem_outlined
                              : Icons.lightbulb_outline,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          item.category == 'report'
                              ? l10n.suggestionCategoryReport
                              : l10n.suggestionCategorySuggestion,
                          style: context.textTheme.titleSmall,
                        ),
                        const Spacer(),
                        Text(
                          item.isRead
                              ? l10n.suggestionStatusRead
                              : l10n.suggestionStatusNew,
                          style: context.textTheme.labelMedium?.copyWith(
                            color: item.isRead
                                ? AppColors.secondary
                                : AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(item.message, style: context.textTheme.bodyMedium),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
        ],
      ),
    );
  }
}

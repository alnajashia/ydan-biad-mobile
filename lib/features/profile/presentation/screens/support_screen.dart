import 'package:flutter/material.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/reference_payload.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import 'suggestions_screen.dart';
import '../../../../core/widgets/app_back_button.dart';

/// «الدعم والمساعدة» — FAQ from the system's real rules and
/// a report channel. Branches live on their own screen
/// («فروعنا», BranchesScreen), separate from this and from
/// «أرسل بلاغاً أو اقتراحاً» (Ahmed, 2026-12-28). No invented
/// contact numbers: the system has none.
class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // FAQ/company from the unified reference payload (cached
    // offline) when the backend carries them; the built-in FAQ
    // is the fallback. Company contacts are shown only when
    // the payload actually has them — never invented.
    final reference = ReferenceStore.current;
    final language = Localizations.localeOf(context).languageCode;
    final faqs = reference.faq.isNotEmpty
        ? <(String, String)>[
            for (final faq in reference.faq)
              (
                ErrorMessages.plainWording(faq.question(language)),
                ErrorMessages.plainWording(faq.answer(language)),
              ),
          ]
        : <(String, String)>[
            (l10n.faqQ1, l10n.faqA1),
            (l10n.faqQ2, l10n.faqA2),
            (l10n.faqQ3, l10n.faqA3),
            (l10n.faqQ4, l10n.faqA4),
            (l10n.faqQ5, l10n.faqA5),
          ];
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(l10n.settingsSupport),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          Text(l10n.settingsFaq, style: context.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          for (final faq in faqs) ...[
            Container(
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: context.theme.dividerColor),
              ),
              child: ExpansionTile(
                shape: const Border(),
                collapsedShape: const Border(),
                title: Text(faq.$1, style: context.textTheme.titleMedium),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        faq.$2,
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (reference.companyPhone.isNotEmpty ||
              reference.companyWhatsapp.isNotEmpty ||
              reference.workingHours(language).isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              reference.companyName(language),
              style: context.textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            if (reference.companyPhone.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.phone_outlined),
                title: Text(reference.companyPhone),
                contentPadding: EdgeInsets.zero,
              ),
            if (reference.companyWhatsapp.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.chat_outlined),
                title: Text(reference.companyWhatsapp),
                contentPadding: EdgeInsets.zero,
              ),
            if (reference.workingHours(language).isNotEmpty)
              ListTile(
                leading: const Icon(Icons.schedule_outlined),
                title: Text(reference.workingHours(language)),
                contentPadding: EdgeInsets.zero,
              ),
          ],
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    const SuggestionsScreen(initialCategory: 'report'),
              ),
            ),
            icon: const Icon(Icons.support_agent_outlined),
            label: Text(l10n.settingsSendReport),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.borderPill,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

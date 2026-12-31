import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../screens/register/terms_screen.dart';

/// The non-dismissible terms popup (Ahmed, 2027-01-01).
///
/// Shown by the root gate whenever a signed-in customer's
/// `terms_accepted_at` is null — right after login, and on app
/// start for a saved session (checked via GET /me). There is
/// no close button, tapping outside does nothing and the back
/// button does nothing: the only ways out are agreeing (the
/// «أوافق على الشروط والأحكام» button at the END of the
/// scroll, same content and agree-at-end rule as the terms
/// screen) or declining, which logs out and stays on login.
/// The app itself is never entered before agreeing.
class TermsGatePopup extends StatefulWidget {
  const TermsGatePopup({
    super.key,
    required this.onAgree,
    required this.onDeclineLogout,
  });

  /// POST /auth/terms/accept via the auth cubit. Returns the
  /// exact error to show inside the popup, or null on success
  /// (the root gate then opens the shell and this popup goes).
  final Future<String?> Function() onAgree;

  /// Declining = logout; the root gate lands back on login.
  final Future<void> Function() onDeclineLogout;

  @override
  State<TermsGatePopup> createState() => _TermsGatePopupState();
}

class _TermsGatePopupState extends State<TermsGatePopup> {
  final _scroll = ScrollController();
  bool _atBottom = false;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    // Short terms that fit without scrolling count as already
    // at the end, so the agree button is reachable.
    WidgetsBinding.instance.addPostFrameCallback((_) => _onScroll());
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final atBottom =
        _scroll.position.pixels >= _scroll.position.maxScrollExtent - 140;
    if (atBottom != _atBottom) setState(() => _atBottom = atBottom);
  }

  void _scrollToBottom() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(
      _scroll.position.maxScrollExtent,
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _agree() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final error = await widget.onAgree();
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _error = error;
    });
  }

  Future<void> _decline() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    await widget.onDeclineLogout();
    if (mounted) setState(() => _submitting = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final sections = termsSectionsFor(context);
    final screen = MediaQuery.sizeOf(context);
    return PopScope(
      // Back never dismisses the popup into the app.
      canPop: false,
      child: Scaffold(
        body: Stack(
          children: [
            // Dimmed backdrop with the logo behind the popup:
            // the customer is still outside the app.
            Positioned.fill(
              child: ColoredBox(
                color: theme.scaffoldBackgroundColor,
                child: Center(
                  child: Image.asset(
                    'assets/images/logo_ydan_biad.png',
                    width: 130,
                  ),
                ),
              ),
            ),
            const Positioned.fill(child: ColoredBox(color: Color(0x8C000000))),
            SafeArea(
              child: Center(
                child: Container(
                  key: const ValueKey('terms-gate-popup'),
                  margin: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                    vertical: AppSpacing.xl,
                  ),
                  constraints: BoxConstraints(
                    maxWidth: 560,
                    maxHeight: screen.height * 0.8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: AppRadius.borderXl,
                    border: Border.all(color: theme.dividerColor),
                  ),
                  child: ClipRRect(
                    borderRadius: AppRadius.borderXl,
                    child: Stack(
                      children: [
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.page,
                                AppSpacing.xl,
                                AppSpacing.page,
                                AppSpacing.md,
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    isEnglish
                                        ? 'Terms and conditions'
                                        : 'الشروط والأحكام',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  Text(
                                    isEnglish
                                        ? 'You must agree to the terms and '
                                              'conditions to use the app'
                                        : 'يجب الموافقة على الشروط والأحكام '
                                              'لاستخدام التطبيق',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Flexible(
                              child: ListView.separated(
                                controller: _scroll,
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.page,
                                  AppSpacing.sm,
                                  AppSpacing.page,
                                  AppSpacing.xl,
                                ),
                                // Sections + the agree button at
                                // the very end of the scroll.
                                itemCount: sections.length + 1,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: AppSpacing.md),
                                itemBuilder: (context, index) {
                                  if (index == sections.length) {
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        if (_error != null) ...[
                                          Text(
                                            _error!,
                                            textAlign: TextAlign.center,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                                  color:
                                                      theme.colorScheme.error,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          const SizedBox(height: AppSpacing.md),
                                        ],
                                        AppButton(
                                          key: const ValueKey('terms-agree'),
                                          label: isEnglish
                                              ? 'I agree to the terms and '
                                                    'conditions'
                                              : 'أوافق على الشروط والأحكام',
                                          height: 56,
                                          isLoading: _submitting,
                                          onPressed: _submitting
                                              ? null
                                              : _agree,
                                        ),
                                      ],
                                    );
                                  }
                                  final section = sections[index];
                                  return TermsSectionCard(
                                    number: index + 1,
                                    title: section.$1,
                                    body: section.$2,
                                  );
                                },
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.page,
                                AppSpacing.sm,
                                AppSpacing.page,
                                AppSpacing.md,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surface,
                                border: Border(
                                  top: BorderSide(color: theme.dividerColor),
                                ),
                              ),
                              child: TextButton(
                                key: const ValueKey('terms-decline-logout'),
                                onPressed: _submitting ? null : _decline,
                                child: Text(
                                  isEnglish
                                      ? 'I do not agree — log out'
                                      : 'لا أوافق — تسجيل الخروج',
                                  style: TextStyle(
                                    color: theme.colorScheme.error,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        // Scroll-to-bottom shortcut, bottom-left
                        // as on the terms screen; hides at the
                        // end, where the agree button sits.
                        if (!_atBottom)
                          Positioned(
                            left: AppSpacing.lg,
                            bottom: AppSpacing.huge + AppSpacing.xxl,
                            child: FloatingActionButton.small(
                              heroTag: 'terms-gate-scroll-to-bottom',
                              tooltip: isEnglish
                                  ? 'Go to the end of the terms'
                                  : 'الانتقال إلى نهاية الشروط',
                              backgroundColor: AppColors.secondary,
                              foregroundColor: AppColors.white,
                              onPressed: _scrollToBottom,
                              child: const Icon(
                                Icons.keyboard_double_arrow_down_rounded,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

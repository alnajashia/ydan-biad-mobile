import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/biometric_login_service.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/screens/change_password_screen.dart';
import '../../../auth/presentation/screens/register/terms_screen.dart';
import '../../../notifications/presentation/screens/notifications_screen.dart';
import '../../../shipment_lifecycle/presentation/screens/prices_screen.dart';
import '../../../locale/presentation/cubit/locale_cubit.dart';
import '../../../theme/presentation/cubit/theme_cubit.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/setting_row.dart';
import 'account_edit_record_screen.dart';
import 'branches_screen.dart';
import 'favorites_screen.dart';
import 'personal_info_screen.dart';
import 'suggestions_screen.dart';
import 'support_screen.dart';

/// «حسابي» — clean-card profile (Ahmed's references, adapted
/// to real features only): soft peach canvas, white identity
/// card with the gender avatar top-centre, name, phone and
/// account status, an orange pill «طلب تعديل الحساب», then
/// grouped white rows (personal info, home address, edit
/// request status, language, appearance, change password).
/// Pending activation: view-only; only the edit request and
/// the saved saved address stay enabled (plus logout).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _authBusy = false;
  AccountEditRequest? _editRequest;
  bool _editRequestLoaded = false;
  String? _addressText;
  bool _biometricAvailable = false;
  bool _biometricEnabled = false;
  bool _biometricConfirmEnabled = false;
  bool _biometricBusy = false;

  @override
  void initState() {
    super.initState();
    _loadEditRequest();
    _loadAddress();
    _loadBiometric();
  }

  Future<void> _loadBiometric() async {
    if (!sl.isRegistered<BiometricLoginService>()) return;
    final service = sl<BiometricLoginService>();
    final available = await service.isAvailable;
    final enabled = await service.isEnabled;
    final confirmEnabled = await service.confirmOpsEnabled;
    if (mounted) {
      setState(() {
        _biometricAvailable = available;
        _biometricEnabled = enabled;
        _biometricConfirmEnabled = confirmEnabled;
      });
    }
  }

  /// Enable: confirm password (verified against the server)
  /// + system fingerprint prompt, then store securely.
  /// Disable: delete the stored credentials at once.
  Future<void> _toggleBiometric(AppUser user, bool turnOn) async {
    if (_biometricBusy) return;
    final l10n = context.l10n;
    final service = sl<BiometricLoginService>();
    if (!turnOn) {
      await service.disable();
      if (mounted) {
        setState(() => _biometricEnabled = false);
        context.showSnackBar(l10n.biometricDisabledMsg);
      }
      return;
    }
    if (!_biometricAvailable) {
      context.showSnackBar(l10n.biometricUnavailable, isError: true);
      return;
    }
    final password = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final controller = TextEditingController();
        return AlertDialog(
          title: Text(ctx.l10n.biometricPasswordTitle),
          content: TextField(
            controller: controller,
            obscureText: true,
            autofocus: true,
            decoration: InputDecoration(labelText: ctx.l10n.passwordLabel),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(ctx.l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(controller.text),
              child: Text(ctx.l10n.enableAction),
            ),
          ],
        );
      },
    );
    if (password == null || password.isEmpty || !mounted) return;
    setState(() => _biometricBusy = true);
    try {
      final verified = await sl<AuthRepository>().login(
        phone: user.phone,
        password: password,
      );
      if (!mounted) return;
      if (!verified.isSuccess) {
        context.showSnackBar(
          verified.failureOrNull?.message ?? l10n.biometricFailed,
          isError: true,
        );
        return;
      }
      final ok = await service.authenticate(l10n.biometricEnableReason);
      if (!mounted) return;
      if (!ok) {
        context.showSnackBar(l10n.biometricFailed, isError: true);
        return;
      }
      await service.enable(phone: user.phone, password: password);
      if (mounted) {
        setState(() => _biometricEnabled = true);
        context.showSnackBar(l10n.biometricEnabledMsg);
      }
    } finally {
      if (mounted) setState(() => _biometricBusy = false);
    }
  }

  Future<void> _loadAddress() async {
    if (!sl.isRegistered<CustomerApiService>()) return;
    try {
      final api = sl<CustomerApiService>();
      final address = await api.getAddress();
      if (address == null) return;
      var text = address.addressLine;
      try {
        final cities = await api.getCities();
        text = address.fullAddress(cities);
      } catch (_) {}
      if (mounted) setState(() => _addressText = text);
    } catch (_) {}
  }

  Future<void> _loadEditRequest() async {
    if (!sl.isRegistered<CustomerApiService>()) return;
    try {
      final request = await sl<CustomerApiService>().getMyAccountEditRequest();
      if (mounted) {
        setState(() {
          _editRequest = request;
          _editRequestLoaded = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _editRequestLoaded = true);
    }
  }

  Future<void> _toggleBiometricConfirm(bool turnOn) async {
    if (_biometricBusy) return;
    final l10n = context.l10n;
    final service = sl<BiometricLoginService>();
    if (!turnOn) {
      await service.setConfirmOps(false);
      if (mounted) {
        setState(() => _biometricConfirmEnabled = false);
        context.showSnackBar(l10n.biometricConfirmDisabledMsg);
      }
      return;
    }
    if (!_biometricAvailable) {
      context.showSnackBar(l10n.biometricUnavailable, isError: true);
      return;
    }
    setState(() => _biometricBusy = true);
    try {
      final ok = await service.authenticate(l10n.biometricEnableReason);
      if (!mounted) return;
      if (!ok) {
        context.showSnackBar(l10n.biometricFailed, isError: true);
        return;
      }
      await service.setConfirmOps(true);
      if (mounted) {
        setState(() => _biometricConfirmEnabled = true);
        context.showSnackBar(l10n.biometricConfirmEnabledMsg);
      }
    } finally {
      if (mounted) setState(() => _biometricBusy = false);
    }
  }

  Future<void> _runAuth(Future<void> Function() fn) async {
    if (_authBusy) return;
    setState(() => _authBusy = true);
    try {
      await fn();
    } finally {
      if (mounted) setState(() => _authBusy = false);
    }
  }

  /// «حالة طلب التعديل» card: shows the request record itself
  /// (status, date, each field old → new), Ahmed 2026-12-31.
  Future<void> _openEditRecord(AppUser user) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            AccountEditRecordScreen(user: user, request: _editRequest),
      ),
    );
    _loadEditRequest();
    _loadAddress();
    _loadBiometric();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, authState) {
        final user = authState is AuthAuthenticated ? authState.user : null;
        final pending = user?.isPendingActivation ?? false;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: context.theme.scaffoldBackgroundColor,
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.lg,
                AppSpacing.page,
                AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppHeaderRow(
                    title: l10n.navAccount,
                    showBack: false,
                    titleStyle: context.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _identityCard(context, user, pending),
                  const SizedBox(height: AppSpacing.lg),
                  _infoCard(context, user),
                  const SizedBox(height: AppSpacing.lg),
                  _section(
                    context,
                    icon: Icons.favorite_border,
                    title: l10n.settingsFavoritesSuggestions,
                    initiallyExpanded: true,
                    rows: [
                      SettingsRow(
                        grouped: true,
                        icon: Icons.favorite_outline,
                        title: l10n.settingsManageFavorites,
                        onTap: pending
                            ? null
                            : () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const FavoritesScreen(),
                                ),
                              ),
                      ),
                      const Divider(height: 1, indent: 68),
                      SettingsRow(
                        grouped: true,
                        icon: Icons.lightbulb_outline,
                        title: l10n.settingsManageSuggestions,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SuggestionsScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _section(
                    context,
                    icon: Icons.shield_outlined,
                    title: l10n.settingsPrivacySecurity,
                    rows: [
                      SettingsRow(
                        grouped: true,
                        icon: Icons.lock_outline,
                        title: l10n.changePasswordTitle,
                        onTap: (user == null || pending)
                            ? null
                            : () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const ChangePasswordScreen(),
                                ),
                              ),
                      ),
                      const Divider(height: 1, indent: 68),
                      SettingsRow(
                        grouped: true,
                        icon: Icons.fingerprint,
                        title: l10n.biometricLoginSetting,
                        onTap: (user == null || pending || _biometricBusy)
                            ? null
                            : () => _toggleBiometric(user, !_biometricEnabled),
                        trailing: Switch(
                          value: _biometricEnabled,
                          activeTrackColor: AppColors.primary,
                          activeThumbColor: AppColors.white,
                          onChanged: (user == null || pending || _biometricBusy)
                              ? null
                              : (v) => _toggleBiometric(user, v),
                        ),
                      ),
                      const Divider(height: 1, indent: 68),
                      SettingsRow(
                        grouped: true,
                        icon: Icons.fingerprint,
                        title: l10n.biometricConfirmSetting,
                        onTap: (user == null || pending || _biometricBusy)
                            ? null
                            : () => _toggleBiometricConfirm(
                                !_biometricConfirmEnabled,
                              ),
                        trailing: Switch(
                          value: _biometricConfirmEnabled,
                          activeTrackColor: AppColors.primary,
                          activeThumbColor: AppColors.white,
                          onChanged: (user == null || pending || _biometricBusy)
                              ? null
                              : _toggleBiometricConfirm,
                        ),
                      ),
                      const Divider(height: 1, indent: 68),
                      SettingsRow(
                        grouped: true,
                        icon: Icons.description_outlined,
                        title: l10n.settingsTerms,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const TermsScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _section(
                    context,
                    icon: Icons.tune_outlined,
                    title: l10n.settingsAdditional,
                    rows: [
                      SettingsRow(
                        grouped: true,
                        icon: Icons.edit_note_outlined,
                        title: l10n.accountEditStatus,
                        subtitle: _editRequestSubtitle(context),
                        onTap: user == null
                            ? null
                            : () => _openEditRecord(user),
                      ),
                      const Divider(height: 1, indent: 68),
                      SettingsRow(
                        grouped: true,
                        icon: Icons.notifications_outlined,
                        title: l10n.settingsNotifications,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const NotificationsScreen(),
                          ),
                        ),
                      ),
                      const Divider(height: 1, indent: 68),
                      SettingsRow(
                        grouped: true,
                        icon: Icons.price_change_outlined,
                        title: l10n.settingsPrices,
                        onTap: pending
                            ? null
                            : () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const PricesScreen(),
                                ),
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _section(
                    context,
                    icon: Icons.support_agent_outlined,
                    title: l10n.settingsSupport,
                    rows: [
                      SettingsRow(
                        grouped: true,
                        icon: Icons.help_outline,
                        title: l10n.settingsFaq,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SupportScreen(),
                          ),
                        ),
                      ),
                      const Divider(height: 1, indent: 68),
                      SettingsRow(
                        grouped: true,
                        icon: Icons.storefront_outlined,
                        title: l10n.settingsBranches,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const BranchesScreen(),
                          ),
                        ),
                      ),
                      const Divider(height: 1, indent: 68),
                      SettingsRow(
                        grouped: true,
                        icon: Icons.rate_review_outlined,
                        title: l10n.settingsSendReport,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SuggestionsScreen(
                              initialCategory: 'report',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _section(
                    context,
                    icon: Icons.palette_outlined,
                    title: l10n.settingsCustomize,
                    initiallyExpanded: true,
                    rows: [
                      SettingsRow(
                        grouped: true,
                        icon: Icons.brightness_6_outlined,
                        title: l10n.settingsAppearance,
                        value: _themeLabel(context),
                        onTap: () => _pickTheme(context),
                      ),
                      const Divider(height: 1, indent: 68),
                      SettingsRow(
                        grouped: true,
                        icon: Icons.language_outlined,
                        title: l10n.settingsLanguage,
                        value:
                            context.watch<LocaleCubit>().state.languageCode ==
                                'ar'
                            ? l10n.languageArabic
                            : l10n.languageEnglish,
                        onTap: () => _pickLanguage(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  OutlinedButton.icon(
                    onPressed: _authBusy
                        ? null
                        : () => _runAuth(
                            () => context.read<AuthCubit>().logout(),
                          ),
                    icon: _authBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.logout_outlined),
                    label: Text(l10n.logout),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.borderPill,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String? _editRequestSubtitle(BuildContext context) {
    final l10n = context.l10n;
    if (!_editRequestLoaded) return null;
    final request = _editRequest;
    if (request == null) return l10n.accountEditNoRequest;
    if (request.isPending) return l10n.accountEditRequestPending;
    if (request.isApproved) return l10n.accountEditRequestApproved;
    if (request.isRejected) {
      final reason = request.rejectionReason;
      return reason == null
          ? l10n.accountEditRequestRejected
          : '${l10n.accountEditRequestRejected} — ${l10n.accountEditRejectionReason}: $reason';
    }
    return null;
  }

  String _themeLabel(BuildContext context) {
    final l10n = context.l10n;
    return switch (context.watch<ThemeCubit>().state) {
      ThemeMode.system => l10n.themeSystem,
      ThemeMode.light => l10n.themeLight,
      ThemeMode.dark => l10n.themeDark,
    };
  }

  Widget _card(BuildContext context, Widget child) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: context.theme.dividerColor),
      ),
      child: child,
    );
  }

  /// Expandable settings section (Jaib-style, brand card):
  /// header row with icon + title + chevron, rows inside.
  Widget _section(
    BuildContext context, {
    required IconData icon,
    required String title,
    required List<Widget> rows,
    bool initiallyExpanded = false,
  }) {
    return _card(
      context,
      Theme(
        data: context.theme.copyWith(dividerColor: AppColors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xs,
          ),
          childrenPadding: const EdgeInsets.only(bottom: AppSpacing.sm),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primaryTint(Theme.of(context).brightness),
              borderRadius: AppRadius.borderMd,
            ),
            child: Icon(icon, size: 21, color: AppColors.primary),
          ),
          title: Text(title, style: context.textTheme.titleMedium),
          children: rows,
        ),
      ),
    );
  }

  Widget _identityCard(BuildContext context, AppUser? user, bool pending) {
    final l10n = context.l10n;
    final statusLabel = pending
        ? l10n.pendingActivationTitle
        : (user?.isActivated ?? false)
        ? l10n.statusActive
        : l10n.statusInactive;
    return _card(
      context,
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xxl,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          children: [
            ProfileAvatar(user: user, radius: 52),
            const SizedBox(height: AppSpacing.md),
            Text(
              user?.fullName ?? '',
              textAlign: TextAlign.center,
              style: context.textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              user?.phone ?? '',
              textAlign: TextAlign.center,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: pending
                    ? AppColors.warningLight
                    : AppColors.secondaryTint(Theme.of(context).brightness),
                borderRadius: AppRadius.borderPill,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    pending
                        ? Icons.hourglass_top_outlined
                        : Icons.verified_outlined,
                    size: 16,
                    color: pending ? AppColors.warning : AppColors.secondary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    statusLabel,
                    style: context.textTheme.labelLarge?.copyWith(
                      color: pending ? AppColors.warning : AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoCard(BuildContext context, AppUser? user) {
    final l10n = context.l10n;
    final rows = <(String, String)>[
      (l10n.fullNameLabel, user?.fullName ?? '—'),
      (l10n.phoneLabel, user?.phone ?? '—'),
      if (user?.gender != null)
        (
          l10n.genderLabel,
          user!.gender == Gender.male ? l10n.genderMale : l10n.genderFemale,
        ),
      (l10n.addressTitle, _addressText ?? '—'),
    ];
    // Whole card tappable (Ahmed, 2026-12-30): one professional
    // button-like surface with ripple, chevron as affordance.
    return _card(
      context,
      Material(
        color: AppColors.transparent,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: user == null
              ? null
              : () async {
                  // Personal info is where «العنوان» is edited:
                  // this tab stays alive in the shell, so reload
                  // on return or the card keeps the old address
                  // (Ahmed, 2026-12-31). The profile refresh
                  // covers an account edit the admin approved
                  // meanwhile (name/phone/identity expiry).
                  final auth = context.read<AuthCubit>();
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PersonalInfoScreen(user: user),
                    ),
                  );
                  if (!mounted) return;
                  _loadAddress();
                  _loadEditRequest();
                  auth.refreshProfile();
                },
          borderRadius: BorderRadius.circular(28),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.personalInfo,
                        style: context.textTheme.titleLarge,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: context.colors.onSurfaceVariant,
                    ),
                  ],
                ),
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                    ),
                    // Address stacked start-aligned (right in Arabic),
                    // city - district - street, never an LTR line.
                    child: rows[i].$1 == l10n.addressTitle
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                rows[i].$1,
                                style: context.textTheme.bodyMedium?.copyWith(
                                  color: context.colors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                rows[i].$2,
                                textDirection: Directionality.of(context),
                                textAlign: TextAlign.start,
                                style: context.textTheme.titleSmall,
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              SizedBox(
                                width: 140,
                                child: Text(
                                  rows[i].$1,
                                  style: context.textTheme.bodyMedium?.copyWith(
                                    color: context.colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Text(
                                  rows[i].$2,
                                  textAlign: TextAlign.start,
                                  style: context.textTheme.titleSmall,
                                ),
                              ),
                            ],
                          ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _pickLanguage(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<LocaleCubit>();
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(l10n.languageArabic),
              trailing: cubit.state.languageCode == 'ar'
                  ? const Icon(Icons.check, color: AppColors.primary)
                  : null,
              onTap: () {
                cubit.setLocale(const Locale('ar'));
                Navigator.of(context).pop();
              },
            ),
            ListTile(
              title: Text(l10n.languageEnglish),
              trailing: cubit.state.languageCode == 'en'
                  ? const Icon(Icons.check, color: AppColors.primary)
                  : null,
              onTap: () {
                cubit.setLocale(const Locale('en'));
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _pickTheme(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<ThemeCubit>();
    Widget option(String label, ThemeMode mode) => ListTile(
      title: Text(label),
      trailing: cubit.state == mode
          ? const Icon(Icons.check, color: AppColors.primary)
          : null,
      onTap: () {
        cubit.setMode(mode);
        Navigator.of(context).pop();
      },
    );
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            option(l10n.themeSystem, ThemeMode.system),
            option(l10n.themeLight, ThemeMode.light),
            option(l10n.themeDark, ThemeMode.dark),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/screens/change_password_screen.dart';
import '../../../locale/presentation/cubit/locale_cubit.dart';
import '../../../theme/presentation/cubit/theme_cubit.dart';
import '../widgets/setting_row.dart';
import 'personal_info_screen.dart';
import 'saved_addresses_screen.dart';

/// The account tab — user/guest header, settings cards, language
/// and appearance pickers, and logout/login CTA.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _authBusy = false;

  Future<void> _runAuth(Future<void> Function() fn) async {
    if (_authBusy) return;
    setState(() => _authBusy = true);
    try {
      await fn();
    } finally {
      if (mounted) setState(() => _authBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, authState) {
        final user = authState is AuthAuthenticated ? authState.user : null;
        final isGuest = authState is AuthGuest;
        return SafeArea(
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
                Text(
                  l10n.profileTitle,
                  textAlign: TextAlign.center,
                  style: context.textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.xl),
                Center(
                  child: CircleAvatar(
                    radius: 48,
                    backgroundColor: AppColors.primaryTint(theme.brightness),
                    child: Text(
                      user?.initial ?? l10n.guestName.characters.first,
                      style: context.textTheme.displayMedium?.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  user?.fullName ?? l10n.guestName,
                  textAlign: TextAlign.center,
                  style: context.textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  user?.phone ?? l10n.guestHint,
                  textAlign: TextAlign.center,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                Text(l10n.accountSettings, style: context.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                SettingsRow(
                  title: l10n.personalInfo,
                  onTap: () {
                    if (user == null) {
                      context.showSnackBar(l10n.guestHint);
                      return;
                    }
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PersonalInfoScreen(user: user),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                SettingsRow(
                  title: l10n.changePasswordTitle,
                  onTap: () {
                    if (user == null) {
                      context.showSnackBar(l10n.guestHint);
                      return;
                    }
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ChangePasswordScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                SettingsRow(
                  title: l10n.savedAddresses,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SavedAddressesScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SettingsRow(
                  title: l10n.language,
                  onTap: () => _pickLanguage(context),
                ),
                const SizedBox(height: AppSpacing.md),
                SettingsRow(
                  title: l10n.appearance,
                  onTap: () => _pickTheme(context),
                ),
                const SizedBox(height: AppSpacing.xxl),
                if (isGuest)
                  AppButton(
                    label: l10n.loginButton,
                    isLoading: _authBusy,
                    onPressed: _authBusy
                        ? null
                        : () => _runAuth(
                            () => context.read<AuthCubit>().exitGuestToLogin(),
                          ),
                  )
                else
                  AppButton(
                    label: l10n.logout,
                    isLoading: _authBusy,
                    onPressed: _authBusy
                        ? null
                        : () => _runAuth(
                            () => context.read<AuthCubit>().logout(),
                          ),
                  ),
              ],
            ),
          ),
        );
      },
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

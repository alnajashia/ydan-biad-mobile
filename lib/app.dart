import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/config/app_config.dart';
import 'core/constants/storage_keys.dart';
import 'core/di/injection.dart';
import 'core/errors/error_messages.dart';
import 'core/network/session_guard.dart';
import 'core/storage/cache_helper.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_validators.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/home/presentation/screens/main_shell_screen.dart';
import 'features/locale/presentation/cubit/locale_cubit.dart';
import 'features/onboarding/presentation/screens/onboarding_screen.dart';
import 'features/theme/presentation/cubit/theme_cubit.dart';
import 'l10n/app_localizations.dart';

/// Root widget. Arabic (RTL) is the default locale; English is a
/// full alternative (the locale feature switches and persists
/// it). The theme is the single brand theme from `core/theme`;
/// the theme feature only switches its mode.
class YdanBiadApp extends StatelessWidget {
  const YdanBiadApp({super.key});

  /// Lets the session guard pop pushed routes back to the root
  /// gate when the account is suspended mid-session.
  static final navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<ThemeCubit>()..load()),
        BlocProvider(create: (_) => sl<LocaleCubit>()..load()),
        BlocProvider(
          create: (_) {
            final cubit = sl<AuthCubit>();
            SessionGuard.onAccountSuspended = () async {
              navigatorKey.currentState?.popUntil((route) => route.isFirst);
              await cubit.accountSuspended();
            };
            return cubit;
          },
        ),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return BlocBuilder<LocaleCubit, Locale>(
            builder: (context, locale) {
              AppValidators.locale = locale.languageCode;
              ErrorMessageLocale.languageCode = locale.languageCode;
              return MaterialApp(
                title: AppConfig.appName,
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: themeMode,
                navigatorKey: navigatorKey,
                locale: locale,
                supportedLocales: const [Locale('ar'), Locale('en')],
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                home: const RootGate(),
              );
            },
          );
        },
      ),
    );
  }
}

/// Decides the first screen, in Ahmed's order:
/// onboarding (first launch only) → login (with register and
/// guest-skip) → the shell (signed-in or guest). A saved session
/// skips login; a remembered guest choice reopens as guest.
class RootGate extends StatefulWidget {
  const RootGate({super.key});

  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> {
  bool? _onboardingDone;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final cache = sl<CacheHelper>();
    final done = cache.getBool(StorageKeys.onboardingDone) ?? false;
    final auth = context.read<AuthCubit>();
    await auth.appStarted();
    if (auth.state is AuthUnauthenticated &&
        await sl<AuthRepository>().isGuest) {
      await auth.restoreGuest();
    }
    if (mounted) setState(() => _onboardingDone = done);
  }

  Future<void> _finishOnboarding() async {
    await sl<CacheHelper>().setBool(StorageKeys.onboardingDone, true);
    if (mounted) setState(() => _onboardingDone = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_onboardingDone == null) return const _Splash();
    if (!_onboardingDone!) {
      return OnboardingScreen(onFinished: _finishOnboarding);
    }
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) => switch (state) {
        AuthUnknown() => const _Splash(),
        AuthAuthenticated() || AuthGuest() => const MainShellScreen(),
        AuthUnauthenticated() => const LoginScreen(),
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFD5C01),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/logo_ydan_biad.png', width: 150),
            const SizedBox(height: 24),
            const CircularProgressIndicator(color: Colors.white),
          ],
        ),
      ),
    );
  }
}

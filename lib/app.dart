import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/config/app_config.dart';
import 'core/constants/storage_keys.dart';
import 'core/di/injection.dart';
import 'core/errors/error_messages.dart';
import 'core/network/session_guard.dart';
import 'core/services/reference_payload.dart';
import 'core/storage/cache_helper.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_validators.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/widgets/terms_gate_popup.dart';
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
              // Status labels come from the backend reference
              // payload: rebuild when a refreshed payload lands so
              // a renamed label shows without restarting the app.
              final reference = ReferenceStore.instance;
              if (reference == null) return _materialApp(locale, themeMode);
              return ValueListenableBuilder<ReferencePayload>(
                valueListenable: reference.payload,
                builder: (context, _, _) => _materialApp(locale, themeMode),
              );
            },
          );
        },
      ),
    );
  }

  Widget _materialApp(Locale locale, ThemeMode themeMode) {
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
      builder: (context, child) =>
          _OfflineBanner(child: child ?? const SizedBox.shrink()),
    );
  }
}

/// Decides the first screen, in Ahmed's order:
/// onboarding (first launch only) → login (with register; no
/// guest entry) → the shell. A saved session skips login; a
/// pending-activation account opens the shell disabled. A
/// signed-in customer who never agreed to the terms
/// (`terms_accepted_at` null — after login, or a saved
/// session checked via GET /me on app start) meets the
/// non-dismissible terms popup instead of the shell: agree
/// (POST /auth/terms/accept) to enter, or decline = logout.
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
        AuthAuthenticated(:final user) when !user.hasAcceptedTerms =>
          TermsGatePopup(
            onAgree: () => context.read<AuthCubit>().acceptTerms(),
            onDeclineLogout: () => context.read<AuthCubit>().logout(),
          ),
        AuthAuthenticated() => const MainShellScreen(),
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

/// Stale/offline notice bar: shown while the device has no
/// connection, or after a read was served from the on-device
/// cache («غير متصل بالإنترنت — تُعرض آخر بيانات محفوظة»).
/// Hidden otherwise, so it never covers the normal UI. When
/// connectivity returns it refreshes the reference payload.
class _OfflineBanner extends StatefulWidget {
  const _OfflineBanner({required this.child});

  final Widget child;

  @override
  State<_OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<_OfflineBanner> {
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    try {
      Connectivity().onConnectivityChanged.listen((results) {
        final offline =
            results.isEmpty ||
            results.every((r) => r == ConnectivityResult.none);
        if (!mounted) return;
        if (_offline && !offline) {
          // Back online: refresh reference data (ETag) and
          // drop the stale notice; screens refetch on entry.
          OfflineState.clearStale();
          // ignore: discarded_futures
          ReferenceStore.instance?.refresh();
        }
        setState(() => _offline = offline);
      }, onError: (_) {});
    } catch (_) {
      // Connectivity plugin unavailable (tests/desktop): the
      // stale-served notice below still works.
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: OfflineState.staleServed,
      builder: (context, stale, child) {
        if (!_offline && !stale) return child!;
        final isEnglish = Localizations.localeOf(context).languageCode == 'en';
        return Column(
          children: [
            Material(
              color: const Color(0xFFB45309),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.cloud_off_outlined,
                        size: 16,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          isEnglish
                              ? 'No internet connection — showing the '
                                    'last saved data'
                              : 'غير متصل بالإنترنت — تُعرض آخر بيانات محفوظة',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(child: child!),
          ],
        );
      },
      child: widget.child,
    );
  }
}

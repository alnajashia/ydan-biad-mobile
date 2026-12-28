// Interface approval screenshots (Ahmed, 2026-12-28): renders
// each interface to ~/workspace/account-model-20261228/
// screenshots/ as a golden PNG. Opt-in only:
//   flutter test --dart-define=SCREENSHOTS=true \
//     --update-goldens test/screenshots_golden_test.dart
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad/core/constants/app_enums.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/core/errors/failure.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/core/utils/result.dart';
import 'package:ydan_biad/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad/features/auth/domain/entities/phone_verification.dart';
import 'package:ydan_biad/features/auth/domain/entities/registration_data.dart';
import 'package:ydan_biad/features/auth/domain/repositories/auth_repository.dart';
import 'package:ydan_biad/features/auth/domain/usecases/login_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/logout_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/refresh_profile_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/restore_session_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/register_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/send_phone_code_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/verify_phone_code_usecase.dart';
import 'package:ydan_biad/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:ydan_biad/features/auth/presentation/cubit/phone_verification_cubit.dart';
import 'package:ydan_biad/features/auth/presentation/cubit/register_cubit.dart';
import 'package:ydan_biad/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:ydan_biad/features/auth/presentation/screens/login_screen.dart';
import 'package:ydan_biad/features/auth/presentation/screens/register/customer_register.dart';
import 'package:ydan_biad/features/home/presentation/screens/main_shell_screen.dart';
import 'package:ydan_biad/features/locale/domain/repositories/locale_repository.dart';
import 'package:ydan_biad/features/locale/domain/usecases/load_locale_usecase.dart';
import 'package:ydan_biad/features/locale/domain/usecases/save_locale_usecase.dart';
import 'package:ydan_biad/features/locale/presentation/cubit/locale_cubit.dart';
import 'package:ydan_biad/features/profile/presentation/screens/account_edit_request_screen.dart';
import 'package:ydan_biad/features/profile/presentation/screens/branches_screen.dart';
import 'package:ydan_biad/features/profile/presentation/screens/personal_info_screen.dart';
import 'package:ydan_biad/features/profile/presentation/screens/favorites_screen.dart';
import 'package:ydan_biad/features/profile/presentation/screens/profile_screen.dart';
import 'package:ydan_biad/features/profile/presentation/screens/suggestions_screen.dart';
import 'package:ydan_biad/features/profile/presentation/screens/support_screen.dart';
import 'package:ydan_biad/features/profile/presentation/screens/saved_addresses_screen.dart';
import 'package:ydan_biad/features/theme/domain/repositories/theme_repository.dart';
import 'package:ydan_biad/features/theme/domain/usecases/load_theme_mode_usecase.dart';
import 'package:ydan_biad/features/theme/domain/usecases/save_theme_mode_usecase.dart';
import 'package:ydan_biad/features/theme/presentation/cubit/theme_cubit.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

const _enabled = bool.fromEnvironment('SCREENSHOTS');

class _FakeApiClient implements ApiClient {
  final Map<String, Object? Function(Object? data)> handlers = {};
  final List<(String, String, Object?)> calls = [];

  void on(String method, String path, Object? Function(Object? data) fn) {
    handlers['$method $path'] = fn;
  }

  Object? _call(String method, String path, Object? data) {
    calls.add((method, path, data));
    final fn = handlers['$method $path'];
    if (fn == null) return {'data': []};
    return fn(data);
  }

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) async => _call('GET', path, queryParameters);

  @override
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
    String? idempotencyKey,
  }) async => _call('POST', path, data);

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => _call('PUT', path, data);

  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => _call('PATCH', path, data);

  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async => _call('DELETE', path, data);

  @override
  Future<void> putFileToPresignedUrl(
    String url, {
    required String filePath,
    required Map<String, String> headers,
    CancelToken? cancelToken,
  }) async => throw UnimplementedError('putFileToPresignedUrl');

  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async => _call('UPLOAD', path, fields);
}

const _activeUser = AppUser(
  id: 9,
  fullName: 'أحمد محمد النجاشي',
  phone: '771234567',
  gender: Gender.male,
  status: UserStatus.active,
  identityType: IdentityType.nationalId,
  identityNumber: '123456789',
  cityId: 2,
  districtId: 21,
);

const _femaleUser = AppUser(
  id: 10,
  fullName: 'سارة محمد',
  phone: '771234568',
  gender: Gender.female,
  status: UserStatus.active,
  identityType: IdentityType.nationalId,
  identityNumber: '987654321',
  cityId: 2,
  districtId: 21,
);

const _pendingUser = AppUser(
  id: 11,
  fullName: 'عميل جديد',
  phone: '771234569',
  gender: Gender.male,
  status: UserStatus.inactive,
  identityType: IdentityType.nationalId,
  identityNumber: '123456',
  cityId: 2,
  districtId: 21,
);

class _FakeAuthRepository implements AuthRepository {
  AppUser? user;

  @override
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  }) async => Success(user!);

  @override
  Future<Result<AppUser>> register(RegistrationData data) async =>
      const ResultFailure(ServerFailure('unused'));

  @override
  Future<Result<PhoneCodeSent>> sendPhoneCode(String phone) async =>
      const Success(PhoneCodeSent(retryAfterSeconds: 0, expiresInSeconds: 900));

  @override
  Future<Result<PhoneVerificationToken>> verifyPhoneCode({
    required String phone,
    required String code,
  }) async =>
      const Success(PhoneVerificationToken(token: 't', expiresInSeconds: 1800));

  @override
  Future<Result<String?>> forgotPassword({required String phone}) async =>
      const Success(null);

  @override
  Future<Result<String?>> resetPassword({
    required String phone,
    required String code,
    required String password,
  }) async => const Success(null);

  @override
  Future<Result<String?>> changePassword({
    required String currentPassword,
    required String password,
  }) async => const Success(null);

  @override
  Future<Result<void>> logout() async => const Success(null);

  @override
  Future<Result<AppUser?>> restoreSession() async => Success(user);

  @override
  Future<Result<AppUser?>> refreshCurrentUser() async => Success(user);
}

class _FakeLocaleRepository implements LocaleRepository {
  @override
  Future<Locale> load() async => const Locale('ar');

  @override
  Future<void> save(Locale locale) async {}
}

class _FakeThemeRepository implements ThemeRepository {
  @override
  Future<ThemeMode> loadThemeMode() async => ThemeMode.system;

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {}
}

Future<void> _loadFonts() async {
  final almarai = FontLoader('Almarai');
  for (final name in [
    'Almarai-Regular',
    'Almarai-Light',
    'Almarai-Bold',
    'Almarai-ExtraBold',
  ]) {
    almarai.addFont(rootBundle.load('assets/fonts/$name.ttf'));
  }
  await almarai.load();
  final icons = File(
    '${Platform.environment['HOME']}/workspace/toolchain/flutter/bin/cache/'
    'artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(await icons.readAsBytes())));
    await loader.load();
  }
}

void main() {
  if (!_enabled) {
    test(
      'screenshots opt-in',
      () {},
      skip: 'pass --dart-define=SCREENSHOTS=true',
    );
    return;
  }

  setUpAll(_loadFonts);

  Future<void> shot(
    WidgetTester tester,
    String name,
    Widget home, {
    AppUser? user,
    bool dark = false,
    double scroll = 0,
    List<String> taps = const [],
  }) async {
    tester.view.physicalSize = const Size(900, 1950);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
    addTearDown(() async => sl.reset());

    final client = _FakeApiClient();
    client.on('GET', '/customer/notifications', (_) => {'data': []});
    client.on(
      'GET',
      '/customer/reference/cities',
      (_) => {
        'data': [
          {
            'id': 2,
            'name_ar': 'تعز',
            'name_en': 'Taiz',
            'code': 'taiz',
            'districts': [
              {
                'id': 21,
                'city_id': 2,
                'name_ar': 'القاهرة',
                'name_en': 'Al Qahirah',
                'code': 'al_qahirah',
              },
              {
                'id': 22,
                'city_id': 2,
                'name_ar': 'المظفر',
                'name_en': 'Al Mudhaffar',
                'code': 'al_mudhaffar',
              },
            ],
          },
          {
            'id': 5,
            'name_ar': 'الحديدة',
            'name_en': 'Al Hudaydah',
            'code': 'al_hudaydah',
            'districts': [
              {
                'id': 51,
                'city_id': 5,
                'name_ar': 'الحوك',
                'name_en': 'Al Hawk',
                'code': 'al_hawk',
              },
            ],
          },
        ],
      },
    );
    client.on(
      'GET',
      '/customer/addresses',
      (_) => {
        'data': {
          'id': 1,
          'label': 'المنزل',
          'city_id': 2,
          'district_id': 21,
          'address': 'شارع جمال، بجوار السوق المركزي',
          'latitude': 13.58,
          'longitude': 44.02,
        },
      },
    );
    client.on(
      'GET',
      '/customer/profile',
      (_) => {
        'customer': {'city_id': 2, 'district_id': 21},
      },
    );
    client.on(
      'GET',
      '/customer/account-edit-requests/mine',
      (_) => {'data': null},
    );
    client.on(
      'GET',
      '/customer/dashboard',
      (_) => {
        'unread_notifications': 2,
        'stats': {
          'in_transit': 1,
          'at_source_branch': 1,
          'delivered': 3,
          'awaiting_pickup': 0,
        },
        'latest_shipments': [],
      },
    );
    client.on(
      'GET',
      '/customer/shipments',
      (_) => {
        'data': [
          {
            'id': 7,
            'tracking_number': 'YB-100245',
            'status': 'in_transit',
            'status_label': 'في الطريق',
            'recipient_name': 'الحسن محمد',
            'recipient_phone': '771234567',
            'is_favorite': true,
          },
        ],
        'counts': {'all': 1},
      },
    );
    client.on(
      'GET',
      '/customer/suggestions',
      (_) => {
        'data': [
          {
            'id': 3,
            'category': 'suggestion',
            'message': 'أقترح إضافة إشعار عند وصول الشحنة إلى فرع التسليم.',
            'status': 'read',
            'created_at': '2026-12-27T10:00:00Z',
          },
        ],
      },
    );
    client.on(
      'GET',
      '/customer/reference/branches',
      (_) => {
        'data': [
          {
            'id': 1,
            'name': 'فرع القاهرة',
            'city_id': 2,
            'district_id': 21,
            'city': {'id': 2, 'name_ar': 'تعز'},
            'district': {'id': 21, 'name_ar': 'القاهرة'},
            'address_details': 'شارع جمال، جوار سوق القاهرة',
            'phone': '777000111',
          },
          {
            'id': 2,
            'name': 'فرع المظفر',
            'city_id': 2,
            'district_id': 22,
            'city': {'id': 2, 'name_ar': 'تعز'},
            'district': {'id': 22, 'name_ar': 'المظفر'},
            'address_details': 'شارع المظفر الرئيسي',
            'phone': '777000222',
          },
        ],
      },
    );
    sl.registerSingleton<CustomerApiService>(CustomerApiService(client));

    final repo = _FakeAuthRepository()..user = user;
    final auth = AuthCubit(
      RestoreSessionUseCase(repo),
      LoginUseCase(repo),
      LogoutUseCase(repo),
      RefreshProfileUseCase(repo),
    );
    addTearDown(auth.close);
    await auth.appStarted();

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: auth),
          BlocProvider(create: (_) => RegisterCubit(RegisterUseCase(repo))),
          BlocProvider(
            create: (_) => PhoneVerificationCubit(
              SendPhoneCodeUseCase(repo),
              VerifyPhoneCodeUseCase(repo),
            ),
          ),
          BlocProvider(
            create: (_) => LocaleCubit(
              LoadLocaleUseCase(_FakeLocaleRepository()),
              SaveLocaleUseCase(_FakeLocaleRepository()),
            ),
          ),
          BlocProvider(
            create: (_) => ThemeCubit(
              LoadThemeModeUseCase(_FakeThemeRepository()),
              SaveThemeModeUseCase(_FakeThemeRepository()),
            ),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: home,
        ),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // Golden rendering does not decode asset images on its
    // own: precache the logo + avatars for real, then repaint.
    final ctx = tester.element(find.byType(MaterialApp));
    await tester.runAsync(() async {
      for (final asset in [
        'assets/images/logo_ydan_biad.png',
        'assets/images/avatar_male.png',
        'assets/images/avatar_female.png',
      ]) {
        await precacheImage(AssetImage(asset), ctx);
      }
    });
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    for (final label in taps) {
      await tester.ensureVisible(find.text(label).first);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text(label).first);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    if (scroll > 0) {
      await tester.drag(find.byType(Scrollable).first, Offset(0, -scroll));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../screenshots/$name.png'),
    );
  }

  testWidgets('01 login', (t) => shot(t, '01_login', const LoginScreen()));
  testWidgets(
    '02 register',
    (t) => shot(t, '02_register', const RegisterScreen()),
  );
  testWidgets(
    '03 profile male',
    (t) => shot(
      t,
      '03_profile_male',
      const Scaffold(body: ProfileScreen()),
      user: _activeUser,
    ),
  );
  testWidgets(
    '04 profile female',
    (t) => shot(
      t,
      '04_profile_female',
      const Scaffold(body: ProfileScreen()),
      user: _femaleUser,
    ),
  );
  testWidgets(
    '05 personal info',
    (t) => shot(
      t,
      '05_personal_info',
      const PersonalInfoScreen(user: _activeUser),
      user: _activeUser,
    ),
  );
  testWidgets(
    '06 shell home + action',
    (t) => shot(
      t,
      '06_shell_home_action_plus',
      const MainShellScreen(),
      user: _activeUser,
    ),
  );
  testWidgets(
    '07 shell shipments search action',
    (t) => shot(
      t,
      '07_shell_shipments_action_search',
      const MainShellScreen(initialIndex: 1),
      user: _activeUser,
    ),
  );
  testWidgets(
    '08 shell tracking search action',
    (t) => shot(
      t,
      '08_shell_tracking_action_search',
      const MainShellScreen(initialIndex: 2),
      user: _activeUser,
    ),
  );
  testWidgets(
    '09 shell account no action',
    (t) => shot(
      t,
      '09_shell_account_no_action',
      const MainShellScreen(initialIndex: 3),
      user: _activeUser,
    ),
  );
  testWidgets(
    '10 pending shell',
    (t) => shot(
      t,
      '10_pending_shell',
      const MainShellScreen(),
      user: _pendingUser,
    ),
  );
  testWidgets(
    '11 pending account',
    (t) => shot(
      t,
      '11_pending_account',
      const MainShellScreen(initialIndex: 3),
      user: _pendingUser,
    ),
  );
  testWidgets(
    '12 account edit request',
    (t) => shot(
      t,
      '12_account_edit_request',
      const AccountEditRequestScreen(user: _activeUser),
      user: _activeUser,
    ),
  );
  testWidgets(
    '13 address',
    (t) => shot(
      t,
      '13_address_home',
      const SavedAddressesScreen(),
      user: _activeUser,
    ),
  );
  testWidgets(
    '14 profile dark',
    (t) => shot(
      t,
      '14_profile_dark',
      const Scaffold(body: ProfileScreen()),
      user: _activeUser,
      dark: true,
    ),
  );
  testWidgets(
    '15 shell home dark',
    (t) => shot(
      t,
      '15_shell_home_dark',
      const MainShellScreen(),
      user: _activeUser,
      dark: true,
    ),
  );
  testWidgets(
    '17 forgot password',
    (t) => shot(
      t,
      '17_forgot_password',
      const ForgotPasswordScreen(initialPhone: '771234567'),
    ),
  );
  testWidgets(
    '18 profile settings sections',
    (t) => shot(
      t,
      '18_profile_settings',
      const Scaffold(body: ProfileScreen()),
      user: _activeUser,
      scroll: 620,
    ),
  );
  testWidgets(
    '19 favorites',
    (t) => shot(t, '19_favorites', const FavoritesScreen(), user: _activeUser),
  );
  testWidgets(
    '20 suggestions',
    (t) =>
        shot(t, '20_suggestions', const SuggestionsScreen(), user: _activeUser),
  );
  testWidgets(
    '21 support',
    (t) => shot(t, '21_support', const SupportScreen(), user: _activeUser),
  );
  testWidgets(
    '22 personal info dark',
    (t) => shot(
      t,
      '22_personal_info_dark',
      const PersonalInfoScreen(user: _activeUser),
      user: _activeUser,
      dark: true,
    ),
  );
  testWidgets(
    '23 profile settings dark',
    (t) => shot(
      t,
      '23_profile_settings_dark',
      const Scaffold(body: ProfileScreen()),
      user: _activeUser,
      dark: true,
      scroll: 620,
    ),
  );
  testWidgets(
    '24 register gender selected',
    (t) => shot(
      t,
      '24_register_gender_selected',
      const RegisterScreen(),
      taps: const ['ذكر'],
    ),
  );
  testWidgets(
    '28 register female selected',
    (t) => shot(
      t,
      '28_register_female_selected',
      const RegisterScreen(),
      taps: const ['أنثى'],
      scroll: 350,
    ),
  );
  testWidgets(
    '25 profile settings expanded',
    (t) => shot(
      t,
      '25_profile_settings_expanded',
      const Scaffold(body: ProfileScreen()),
      user: _activeUser,
      taps: const ['الخصوصية والأمان', 'إعدادات إضافية', 'الدعم والمساعدة'],
      scroll: 1500,
    ),
  );
  testWidgets(
    '26 branches',
    (t) => shot(t, '26_branches', const BranchesScreen(), user: _activeUser),
  );
  testWidgets(
    '27 report',
    (t) => shot(
      t,
      '27_report',
      const SuggestionsScreen(initialCategory: 'report'),
      user: _activeUser,
    ),
  );
  testWidgets(
    '16 login dark',
    (t) => shot(t, '16_login_dark', const LoginScreen(), dark: true),
  );
}

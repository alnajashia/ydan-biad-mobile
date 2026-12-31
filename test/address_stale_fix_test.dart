// Regression (Ahmed, 2026-12-31): «العميل عندما يغير عنوانه يتغير في
// قاعدة البيانات لكنه لا يتغير في الواجهة الخاصة بالعميل» — the one
// saved address is the single source of truth, so every customer
// surface must show the new address immediately after saving:
// «حسابي» card, personal-info city/district rows, and the
// home-delivery address choice. No stale copy may survive.
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad/core/constants/app_enums.dart';
import 'package:ydan_biad/core/constants/storage_keys.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/core/errors/failure.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/storage/cache_helper.dart';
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
import 'package:ydan_biad/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:ydan_biad/features/locale/domain/repositories/locale_repository.dart';
import 'package:ydan_biad/features/locale/domain/usecases/load_locale_usecase.dart';
import 'package:ydan_biad/features/locale/domain/usecases/save_locale_usecase.dart';
import 'package:ydan_biad/features/locale/presentation/cubit/locale_cubit.dart';
import 'package:ydan_biad/features/profile/presentation/screens/personal_info_screen.dart';
import 'package:ydan_biad/features/profile/presentation/screens/profile_screen.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/screens/home_delivery_screen.dart';
import 'package:ydan_biad/features/theme/domain/repositories/theme_repository.dart';
import 'package:ydan_biad/features/theme/domain/usecases/load_theme_mode_usecase.dart';
import 'package:ydan_biad/features/theme/domain/usecases/save_theme_mode_usecase.dart';
import 'package:ydan_biad/features/theme/presentation/cubit/theme_cubit.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

class _FakeApiClient implements ApiClient {
  final Map<String, Object? Function(Object? data)> handlers = {};
  final List<(String, String, Object?)> calls = [];
  void on(String m, String p, Object? Function(Object?) fn) =>
      handlers['$m $p'] = fn;
  Object? _call(String m, String p, Object? d) {
    calls.add((m, p, d));
    final fn = handlers['$m $p'];
    if (fn == null) throw UnimplementedError('$m $p');
    return fn(d);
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
  }) async => throw UnimplementedError();
  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int, int)? onProgress,
    CancelToken? cancelToken,
  }) async => _call('UPLOAD', path, fields);
}

const _user = AppUser(
  id: 9,
  fullName: 'عميل جديد',
  phone: '771234567',
  gender: Gender.male,
  status: UserStatus.active,
  cityId: 3,
  districtId: 7,
);

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  }) async => const Success(_user);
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
  Future<Result<AppUser?>> restoreSession() async => const Success(_user);
  @override
  Future<Result<AppUser?>> refreshCurrentUser() async => const Success(_user);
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

const _citiesPayload = {
  'data': [
    {
      'id': 3,
      'name_ar': 'أمانة العاصمة',
      'districts': [
        {'id': 7, 'city_id': 3, 'name_ar': 'بني الحارث'},
      ],
    },
    {
      'id': 5,
      'name_ar': 'الحديدة',
      'districts': [
        {'id': 51, 'city_id': 5, 'name_ar': 'الحوك'},
      ],
    },
  ],
};

Future<void> _pump(WidgetTester tester, [int times = 12]) async {
  for (var i = 0; i < times; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Widget _app(Widget home, AuthCubit auth) => MultiBlocProvider(
  providers: [
    BlocProvider<AuthCubit>.value(value: auth),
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
    theme: AppTheme.light,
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
);

const _screenshots = bool.fromEnvironment('SCREENSHOTS');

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
  if (_screenshots) setUpAll(_loadFonts);
  testWidgets('editing the address in personal info updates the '
      '«حسابي» card on return (no stale copy)', (tester) async {
    tester.view.physicalSize = const Size(900, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
    addTearDown(() async => sl.reset());

    var line = 'بيت المعصوب';
    final client = _FakeApiClient();
    client.on('GET', '/customer/reference/cities', (_) => _citiesPayload);
    client.on(
      'GET',
      '/customer/addresses',
      (_) => {
        'data': {
          'id': 1,
          'label': 'العنوان',
          'city_id': 3,
          'district_id': 7,
          'address_line': line,
          'is_default': true,
        },
      },
    );
    client.on('POST', '/customer/addresses', (data) {
      line = (data as Map)['address_line'] as String;
      return {
        'address': {
          'id': 1,
          'label': 'العنوان',
          'city_id': 3,
          'district_id': 7,
          'address_line': line,
          'is_default': true,
        },
      };
    });
    client.on(
      'GET',
      '/customer/account-edit-requests/mine',
      (_) => {'data': null},
    );
    sl.registerSingleton<CustomerApiService>(CustomerApiService(client));

    final repo = _FakeAuthRepository();
    final auth = AuthCubit(
      RestoreSessionUseCase(repo),
      LoginUseCase(repo),
      LogoutUseCase(repo),
      RefreshProfileUseCase(repo),
    );
    addTearDown(auth.close);
    await auth.appStarted();

    await tester.pumpWidget(_app(const ProfileScreen(), auth));
    await _pump(tester);
    expect(find.textContaining('بيت المعصوب'), findsOneWidget);

    // Open personal info from the card, edit the address there.
    await tester.tap(find.text('المعلومات الشخصية'));
    await _pump(tester);
    expect(find.byType(PersonalInfoScreen), findsOneWidget);
    await tester.ensureVisible(find.text('تعديل العنوان'));
    await tester.tap(find.text('تعديل العنوان'));
    await _pump(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'بيت المعصوب'),
      'حي جديد',
    );
    await tester.pump();
    await tester.tap(find.text('تعديل'));
    await _pump(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.textContaining('حي جديد'), findsOneWidget);

    // Back to «حسابي»: the card must already show the new address.
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await _pump(tester);
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.textContaining('حي جديد'), findsOneWidget);
    expect(find.textContaining('بيت المعصوب'), findsNothing);
    if (_screenshots) {
      // Approval screenshot (Ahmed): «حسابي» right after editing
      // the address and returning — new address already shown.
      //   flutter test --dart-define=SCREENSHOTS=true \
      //     --update-goldens test/address_stale_fix_test.dart
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../../../address-stale-fix-screenshots/'
          '01_account_new_address_after_edit.png',
        ),
      );
    }
  });

  testWidgets('personal-info city/district rows follow the saved '
      'address, not the login-time user snapshot', (tester) async {
    tester.view.physicalSize = const Size(900, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
    addTearDown(() async => sl.reset());

    final client = _FakeApiClient();
    client.on('GET', '/customer/reference/cities', (_) => _citiesPayload);
    // Saved address already moved to الحديدة/الحوك; the signed-in
    // user snapshot still carries أمانة العاصمة/بني الحارث ids.
    client.on(
      'GET',
      '/customer/addresses',
      (_) => {
        'data': {
          'id': 1,
          'label': 'العنوان',
          'city_id': 5,
          'district_id': 51,
          'address_line': 'شارع الميناء',
          'is_default': true,
        },
      },
    );
    sl.registerSingleton<CustomerApiService>(CustomerApiService(client));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const PersonalInfoScreen(user: _user),
      ),
    );
    await _pump(tester);
    expect(find.text('الحديدة'), findsWidgets);
    expect(find.text('الحوك'), findsWidgets);
    expect(find.text('أمانة العاصمة'), findsNothing);
    expect(find.text('بني الحارث'), findsNothing);
  });

  testWidgets('home delivery offers the saved (edited) address, '
      'never the stale registration address beside it', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
    addTearDown(() async => sl.reset());

    final client = _FakeApiClient();
    client.on(
      'GET',
      '/customer/profile',
      (_) => {
        'customer': {
          'city_id': 3,
          'district_id': 7,
          'current_address': 'العنوان القديم',
        },
      },
    );
    client.on(
      'GET',
      '/customer/addresses',
      (_) => {
        'data': {
          'id': 1,
          'label': 'العنوان',
          'city_id': 5,
          'district_id': 51,
          'address_line': 'العنوان الجديد',
          'is_default': true,
        },
      },
    );
    client.on('GET', '/customer/reference/cities', (_) => _citiesPayload);
    client.on('POST', '/customer/shipments/7/request-home-delivery', (_) {
      return {
        'id': 7,
        'tracking_number': 'YD-0007',
        'status': 'awaiting_delivery',
        'recipient_name': 'أحمد',
        'recipient_phone': '777000000',
      };
    });
    sl.registerSingleton<CustomerApiService>(CustomerApiService(client));

    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('ar'),
        supportedLocales: [Locale('ar'), Locale('en')],
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: HomeDeliveryScreen(
          shipment: RemoteShipment(
            id: 7,
            trackingNumber: 'YD-0007',
            status: 'awaiting_delivery',
            recipientName: 'أحمد',
            recipientPhone: '777000000',
          ),
        ),
      ),
    );
    await _pump(tester);
    expect(find.textContaining('العنوان الجديد'), findsOneWidget);
    expect(find.textContaining('العنوان القديم'), findsNothing);

    // The default choice is the saved address itself.
    await tester.tap(find.text('تأكيد التوصيل للمنزل'));
    await _pump(tester);
    final post = client.calls.firstWhere(
      (c) => c.$2 == '/customer/shipments/7/request-home-delivery',
    );
    expect((post.$3 as Map)['address_id'], 1);
  });

  test('saveAddress invalidates the cached profile too, so the '
      'offline copy cannot resurrect the old address', () async {
    SharedPreferences.setMockInitialValues({});
    final cache = await CacheHelper.create();
    await cache.setJson(StorageKeys.cachedAddress, {'main': {}});
    await cache.setJson(StorageKeys.cachedProfile, {'main': {}});
    final client = _FakeApiClient();
    client.on(
      'POST',
      '/customer/addresses',
      (_) => {
        'address': {'id': 1, 'label': 'العنوان', 'address_line': 'حي جديد'},
      },
    );
    final api = CustomerApiService(client, cache);
    await api.saveAddress(label: 'العنوان', cityId: 5, addressLine: 'حي جديد');
    expect(cache.contains(StorageKeys.cachedAddress), isFalse);
    expect(cache.contains(StorageKeys.cachedProfile), isFalse);
  });
}

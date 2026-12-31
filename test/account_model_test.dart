import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad/core/constants/app_enums.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/core/errors/failure.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/network/session_guard.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/core/utils/result.dart';
import 'package:ydan_biad/features/auth/data/models/user_model.dart';
import 'package:ydan_biad/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad/features/auth/domain/entities/phone_verification.dart';
import 'package:ydan_biad/features/auth/domain/entities/registration_data.dart';
import 'package:ydan_biad/features/auth/domain/repositories/auth_repository.dart';
import 'package:ydan_biad/features/auth/domain/usecases/login_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/logout_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/refresh_profile_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/restore_session_usecase.dart';
import 'package:ydan_biad/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:ydan_biad/features/home/presentation/screens/main_shell_screen.dart';
import 'package:ydan_biad/features/locale/domain/repositories/locale_repository.dart';
import 'package:ydan_biad/features/profile/presentation/widgets/profile_avatar.dart';
import 'package:ydan_biad/features/locale/domain/usecases/load_locale_usecase.dart';
import 'package:ydan_biad/features/locale/domain/usecases/save_locale_usecase.dart';
import 'package:ydan_biad/features/locale/presentation/cubit/locale_cubit.dart';
import 'package:ydan_biad/features/theme/domain/repositories/theme_repository.dart';
import 'package:ydan_biad/features/theme/domain/usecases/load_theme_mode_usecase.dart';
import 'package:ydan_biad/features/theme/domain/usecases/save_theme_mode_usecase.dart';
import 'package:ydan_biad/features/theme/presentation/cubit/theme_cubit.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

class _FakeApiClient implements ApiClient {
  final Map<String, Object? Function(Object? data)> handlers = {};
  final List<(String, String, Object?)> calls = [];

  void on(String method, String path, Object? Function(Object? data) fn) {
    handlers['$method $path'] = fn;
  }

  Object? _call(String method, String path, Object? data) {
    calls.add((method, path, data));
    final fn = handlers['$method $path'];
    if (fn == null) throw UnimplementedError('$method $path');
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

const _pendingUser = AppUser(
  id: 9,
  fullName: 'عميل جديد',
  phone: '771234567',
  gender: Gender.male,
  status: UserStatus.inactive,
  identityType: IdentityType.nationalId,
  identityNumber: '123456',
  cityId: 3,
  districtId: 7,
);

class _FakeAuthRepository implements AuthRepository {
  AppUser? user = _pendingUser;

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

void main() {
  group('pending activation model', () {
    test('inactive / pending spellings are pending, active is not', () {
      for (final status in ['inactive', 'pending', 'pending_activation']) {
        final user = UserModel.fromJson({
          'id': 1,
          'full_name': 'أ',
          'phone': '771234567',
          'status': status,
          'customer': {'city_id': 3, 'district_id': 7},
        });
        expect(user.isPendingActivation, isTrue, reason: status);
        expect(user.cityId, 3);
        expect(user.districtId, 7);
      }
      final active = UserModel.fromJson({
        'id': 1,
        'full_name': 'أ',
        'phone': '771234567',
        'status': 'active',
      });
      expect(active.isPendingActivation, isFalse);
      expect(active.isActivated, isTrue);
    });

    test('pending refusals never sign the user out; suspended does', () {
      for (final data in [
        {'code': 'account_pending_activation', 'message': 'pending'},
        {'message': 'حسابك بانتظار تفعيل مدير النظام'},
        {'message': 'حسابك غير مفعّل بعد'},
      ]) {
        expect(
          SessionGuard.isAccountSuspendedResponse(statusCode: 403, data: data),
          isFalse,
          reason: '$data',
        );
      }
      expect(
        SessionGuard.isAccountSuspendedResponse(
          statusCode: 403,
          data: {'code': 'account_suspended', 'message': 'حسابك موقوف'},
        ),
        isTrue,
      );
    });
  });

  group('account-edit requests API', () {
    test(
      'submit posts exactly the requested fields, no direct change',
      () async {
        final client = _FakeApiClient();
        client.on('POST', '/customer/account-edit-requests', (data) {
          return {
            'request': {'id': 4, 'status': 'pending', ...(data as Map)},
          };
        });
        final api = CustomerApiService(client);
        final result = await api.submitAccountEditRequest(
          name: 'الاسم الجديد',
          phone: '771234567',
          gender: 'female',
          identityType: 'passport',
          identityNumber: 'P123',
          identityExpiryDate: '2030-01-01',
          cityId: 3,
          districtId: 7,
        );
        expect(result?.isPending, isTrue);
        final call = client.calls.single;
        expect(call.$1, 'POST');
        expect(call.$2, '/customer/account-edit-requests');
        expect(call.$3, {
          'name': 'الاسم الجديد',
          'phone': '771234567',
          'gender': 'female',
          'identity_type': 'passport',
          'identity_number': 'P123',
          'identity_expiry_date': '2030-01-01',
          'city_id': 3,
          'district_id': 7,
        });
      },
    );

    test('mine parses rejected status + reason, and null when none', () async {
      final client = _FakeApiClient();
      client.on('GET', '/customer/account-edit-requests/mine', (_) {
        return {
          'data': {
            'id': 4,
            'status': 'rejected',
            'rejection_reason': 'رقم الهوية غير مطابق للبطاقة',
            'name': 'الاسم الجديد',
            'city_id': 3,
            'district_id': 7,
          },
        };
      });
      final api = CustomerApiService(client);
      final mine = await api.getMyAccountEditRequest();
      expect(mine?.isRejected, isTrue);
      expect(mine?.rejectionReason, 'رقم الهوية غير مطابق للبطاقة');
      expect(mine?.name, 'الاسم الجديد');

      final empty = _FakeApiClient()
        ..on(
          'GET',
          '/customer/account-edit-requests/mine',
          (_) => {'data': null},
        );
      expect(await CustomerApiService(empty).getMyAccountEditRequest(), isNull);
    });
  });

  testWidgets('pending shell: banner + tabs, content disabled, bell and '
      'account actions live, activation unlocks', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
    addTearDown(() async => sl.reset());

    final client = _FakeApiClient();
    client.on('GET', '/customer/notifications', (_) => {'data': []});
    client.on('GET', '/customer/reference/cities', (_) => {'data': []});
    client.on('GET', '/customer/addresses', (_) => {'data': null});
    client.on(
      'GET',
      '/customer/profile',
      (_) => {
        'customer': {'city_id': 3, 'district_id': 7},
      },
    );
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
    expect(auth.isPendingActivation, isTrue);

    await tester.pumpWidget(
      MultiBlocProvider(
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
          home: const MainShellScreen(),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Normal shell: banner, four tabs, notifications bell.
    expect(find.text('حسابك قيد التفعيل'), findsOneWidget);
    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
    // Pill bar: selected tab labelled, the rest icons only,
    // plus the separate circular action (disabled pending).
    expect(find.text('الرئيسية'), findsOneWidget);
    // Tabs/action are approved SVG icons now, keyed in the nav.
    expect(find.byKey(const ValueKey('bottom-nav-icon-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('bottom-nav-icon-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('bottom-nav-icon-3')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('bottom-nav-action-add')),
      findsOneWidget,
    );
    // Home actions are inert while pending.
    final create = tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text('إنشاء شحنة جديدة'),
        matching: find.byWidgetPredicate((w) => w is ElevatedButton),
      ),
    );
    expect(create.onPressed, isNotNull); // absorbed, not removed
    await tester.tap(find.text('إنشاء شحنة جديدة'), warnIfMissed: false);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('طلب شحنة جديدة'), findsNothing);
    // No dashboard/shipments calls while pending.
    expect(client.calls.where((c) => c.$2.contains('dashboard')), isEmpty);
    expect(client.calls.where((c) => c.$2 == '/customer/shipments'), isEmpty);

    // Notifications open (and refresh the profile).
    await tester.tap(find.byIcon(Icons.notifications_outlined));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('الإشعارات'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Account tab: view-only profile, edit request + saved
    // address live, password locked; theme/language stay live.
    await tester.tap(find.byKey(const ValueKey('bottom-nav-icon-3')));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('المعلومات الشخصية'), findsOneWidget);
    // No prominent edit-request button on «حسابي» (Ahmed):
    // it lives inside personal info; address is a row there.
    expect(find.text('طلب تعديل الحساب'), findsNothing);
    expect(find.text('العنوان'), findsOneWidget);
    expect(find.byType(ProfileAvatar), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsWidgets);

    await tester.tap(find.byIcon(Icons.chevron_right).first);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('تعديل العنوان'), findsOneWidget);
    await tester.tap(find.text('طلب تعديل الحساب'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('إرسال طلب التعديل'), findsOneWidget);
    // Prefilled from the profile.
    expect(find.text('عميل جديد'), findsOneWidget);
    expect(find.text('123456'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    await tester.tap(find.text('تعديل العنوان'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // Popup, not a separate screen: no «المنزل», cancel closes.
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('المنزل'), findsNothing);
    await tester.tap(find.text('إلغاء'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Activation + refresh unlocks the shell in place.
    repo.user = const AppUser(
      id: 9,
      fullName: 'عميل جديد',
      phone: '771234567',
      status: UserStatus.active,
      accountVerifiedAt: '2026-12-28T00:00:00Z',
    );
    await auth.refreshProfile();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('حسابك قيد التفعيل'), findsNothing);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
  });
}

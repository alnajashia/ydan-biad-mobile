import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/constants/app_enums.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/core/utils/result.dart';
import 'package:ydan_biad/features/auth/domain/entities/app_user.dart';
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
import 'package:ydan_biad/features/profile/presentation/screens/account_edit_request_screen.dart';
import 'package:ydan_biad/features/profile/presentation/screens/personal_info_screen.dart';
import 'package:ydan_biad/features/profile/presentation/screens/profile_screen.dart';
import 'package:ydan_biad/features/profile/presentation/widgets/orange_circles_background.dart';
import 'package:ydan_biad/features/theme/domain/repositories/theme_repository.dart';
import 'package:ydan_biad/features/theme/domain/usecases/load_theme_mode_usecase.dart';
import 'package:ydan_biad/features/theme/domain/usecases/save_theme_mode_usecase.dart';
import 'package:ydan_biad/features/theme/presentation/cubit/theme_cubit.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

const _user = AppUser(
  id: 1,
  fullName: 'معصوب معصوبو',
  phone: '771234567',
  gender: Gender.male,
  status: UserStatus.active,
  identityType: IdentityType.nationalId,
  identityNumber: '123456',
  identityExpiryDate: '2030-01-01',
  cityId: 2,
  districtId: 21,
);

class _FakeApiClient implements ApiClient {
  bool hangAddress = false;

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) async {
    if (path.contains('account-edit-requests')) {
      throw Exception('offline');
    }
    if (path.contains('addresses')) {
      if (hangAddress) return Completer<Object?>().future;
      return {
        'data': {
          'id': 1,
          'label': 'العنوان',
          'city_id': 2,
          'district_id': 21,
          'address': 'شارع جمال',
        },
      };
    }
    if (path.contains('cities')) {
      return {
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
            ],
          },
        ],
      };
    }
    return {'data': null};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<Result<AppUser?>> restoreSession() async =>
      const Success<AppUser?>(_user);

  @override
  Future<Result<AppUser?>> refreshCurrentUser() async =>
      const Success<AppUser?>(_user);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLocaleRepository implements LocaleRepository {
  @override
  Future<Locale> load() async => const Locale('ar');

  @override
  Future<void> save(Locale locale) async {}
}

class _FakeThemeRepository implements ThemeRepository {
  @override
  Future<ThemeMode> loadThemeMode() async => ThemeMode.dark;

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {}
}

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  void Function(_FakeApiClient)? configure,
}) async {
  await sl.reset();
  addTearDown(() async => sl.reset());
  final client = _FakeApiClient();
  configure?.call(client);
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
        theme: AppTheme.dark,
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
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('personal info card: whole card tappable with ripple', (
    tester,
  ) async {
    await _pump(tester, const Scaffold(body: ProfileScreen()));
    // Plain account background like the other tabs: no circles/blur.
    expect(find.byType(OrangeCirclesBackground), findsNothing);
    expect(find.byType(ImageFiltered), findsNothing);
    // Tap a row inside the card, not the chevron.
    await tester.ensureVisible(find.text('الاسم الكامل'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('الاسم الكامل'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(PersonalInfoScreen), findsOneWidget);
  });

  testWidgets('account edit: expiry field, no status card/city/district', (
    tester,
  ) async {
    await _pump(tester, const AccountEditRequestScreen(user: _user));
    expect(find.text('تعذّر تحميل حالة طلب التعديل'), findsNothing);
    expect(find.text('المدينة'), findsNothing);
    expect(find.text('المديرية'), findsNothing);
    await tester.ensureVisible(find.text('تاريخ الانتهاء'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('تاريخ الانتهاء'), findsOneWidget);
    expect(find.text('2030-01-01'), findsOneWidget);
    expect(find.text('إرسال طلب التعديل'), findsOneWidget);
  });

  testWidgets('address edit: popup opens immediately with loading', (
    tester,
  ) async {
    await _pump(
      tester,
      const PersonalInfoScreen(user: _user),
      configure: (c) => c.hangAddress = true,
    );
    await tester.ensureVisible(find.text('تعديل العنوان'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('تعديل العنوان'));
    await tester.pump();
    // Before any data arrives: dialog + spinner already visible.
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsWidgets);
  });
}

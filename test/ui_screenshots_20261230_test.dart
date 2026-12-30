// Approval screenshots (Ahmed, 2026-12-30): greeting far
// left, blurred account background, account-edit form without
// status card / city / district, address popup loading.
// Opt-in only:
//   flutter test --dart-define=SCREENSHOTS=true \
//     --update-goldens test/ui_screenshots_20261230_test.dart
import 'dart:async';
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
import 'package:ydan_biad/core/errors/error_model.dart';
import 'package:ydan_biad/core/errors/exceptions.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/services/biometric_login_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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
import 'package:ydan_biad/features/auth/presentation/screens/login_screen.dart';
import 'package:ydan_biad/features/auth/presentation/screens/register/terms_screen.dart';
import 'package:ydan_biad/features/home/presentation/screens/home_screen.dart';
import 'package:ydan_biad/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:ydan_biad/features/locale/domain/repositories/locale_repository.dart';
import 'package:ydan_biad/features/locale/domain/usecases/load_locale_usecase.dart';
import 'package:ydan_biad/features/locale/domain/usecases/save_locale_usecase.dart';
import 'package:ydan_biad/features/locale/presentation/cubit/locale_cubit.dart';
import 'package:ydan_biad/features/profile/presentation/screens/account_edit_request_screen.dart';
import 'package:ydan_biad/features/profile/presentation/screens/personal_info_screen.dart';
import 'package:ydan_biad/features/profile/presentation/screens/profile_screen.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/screens/prices_screen.dart';
import 'package:ydan_biad/features/shipment_lifecycle/domain/entities/parcel.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/screens/shipment_wizard_screen.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/steps/shipment_details_step.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/widgets/wizard_chrome.dart';
import 'package:ydan_biad/features/tracking/presentation/screens/shipment_tracking_screen.dart';
import 'package:ydan_biad/features/theme/domain/repositories/theme_repository.dart';
import 'package:ydan_biad/features/theme/domain/usecases/load_theme_mode_usecase.dart';
import 'package:ydan_biad/features/theme/domain/usecases/save_theme_mode_usecase.dart';
import 'package:ydan_biad/features/theme/presentation/cubit/theme_cubit.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

const _enabled = bool.fromEnvironment('SCREENSHOTS');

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
  bool failEditRequestStatus = false;
  bool recipientFound = true;

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) async {
    if (path.contains('recipients/search')) {
      if (!recipientFound) {
        throw NotFoundException(
          const ErrorModel(statusCode: 404, message: 'Not found'),
        );
      }
      return {
        'recipient': {
          'name': 'حمزة محمد',
          'phone': '774871117',
          'city': 'أمانة العاصمة',
          'district': 'بني الحارث',
        },
      };
    }
    if (path.contains('account-edit-requests') && failEditRequestStatus) {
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
    if (path.contains('shipments/track')) {
      return {
        'shipment': {
          'id': 7,
          'tracking_number': 'YB-DO6YAO',
          'status': 'at_source_branch',
          'pickup_method': 'another_address',
          'recipient_name': 'الحسن محمد',
          'recipient_phone': '771234567',
          'pickup_person': 'معصوب معصوبو',
          'sender_branch': {'id': 1, 'name': 'فرع أمانة العاصمة - المدينة'},
          'receiver_branch': {'id': 2, 'name': 'فرع تعز - القاهرة'},
          'total_weight': 5,
          'total_price': 5400,
          'parcels_count': 1,
          'tracking_events': [
            {
              'status': 'awaiting_pickup',
              'title': 'تم إنشاء الشحنة',
              'occurred_at': '2026-12-27T22:59:00',
            },
            {
              'status': 'to_source_branch',
              'title': 'تم استلام الشحنة من المرسل',
              'occurred_at': '2026-12-27T23:04:00',
            },
            {
              'status': 'at_source_branch',
              'title': 'تم استلام الشحنة في الفرع',
              'occurred_at': '2026-12-27T23:29:00',
            },
            {
              'status': 'at_source_branch',
              'title': 'تم تحويل الشحنة إلى المخزن',
              'occurred_at': '2026-12-27T23:40:00',
            },
          ],
        },
      };
    }
    if (path.contains('notifications')) {
      return {
        'data': [
          {
            'id': 1,
            'title': 'تم إنشاء الشحنة #YB-DO6YAO',
            'body':
                'تم استلام طلب الشحنة للمستلم الحسن محمد. '
                'رمز التحقق عند الاستلام: 123456',
            'created_at': DateTime.now().toIso8601String(),
            'is_read': false,
            'shipment_tracking_number': 'YB-DO6YAO',
          },
          {
            'id': 3,
            'title': 'تم تحويل الشحنة إلى المخزن',
            'body': 'استلمها أمين المخزن من السائق',
            'created_at': DateTime.now().toIso8601String(),
            'is_read': false,
            'shipment_tracking_number': 'YB-DO6YAO',
          },
          {
            'id': 2,
            'title': 'تم تفعيل حسابك',
            'body': 'حسابك مفعّل الآن',
            'created_at': DateTime.now()
                .subtract(const Duration(days: 3))
                .toIso8601String(),
            'is_read': true,
          },
        ],
      };
    }
    if (path.contains('prices')) {
      return {
        'data': [
          {
            'source_city_id': 1,
            'destination_city_id': 2,
            'source_city_name': 'أمانة العاصمة',
            'destination_city_name': 'تعز',
            'price_per_kg': 1000,
          },
        ],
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
            'delivery_price': 500,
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
                'delivery_price': 700,
              },
            ],
          },
          {
            'id': 1,
            'name_ar': 'أمانة العاصمة',
            'name_en': 'Sanaa',
            'code': 'sanaa',
            'districts': [
              {
                'id': 11,
                'city_id': 1,
                'name_ar': 'المدينة',
                'name_en': 'Al Madina',
                'code': 'al_madina',
                'delivery_price': 600,
              },
              {
                'id': 12,
                'city_id': 1,
                'name_ar': 'شعوب بلا سعر',
                'name_en': 'Shoub',
                'code': 'shoub',
              },
            ],
          },
          {
            'id': 3,
            'name_ar': 'عدن بلا سعر',
            'name_en': 'Aden',
            'code': 'aden',
            'districts': [
              {
                'id': 31,
                'city_id': 3,
                'name_ar': 'كريتر بلا سعر',
                'name_en': 'Crater',
                'code': 'crater',
              },
            ],
          },
        ],
      };
    }
    if (path.contains('dashboard')) {
      return {
        'unread_notifications': 3,
        'stats': {'in_transit': 2, 'at_source_branch': 2, 'delivered': 0},
        'latest_shipments': [],
      };
    }
    if (path.contains('profile')) {
      return {
        'customer': {'city_id': 2, 'district_id': 21},
      };
    }
    return {'data': null};
  }

  @override
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    String? idempotencyKey,
    CancelToken? cancelToken,
  }) async => {'data': null};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBiometricService extends BiometricLoginService {
  _FakeBiometricService() : super(const FlutterSecureStorage());

  @override
  Future<bool> get isAvailable async => true;

  @override
  Future<bool> get isEnabled async => true;

  @override
  Future<bool> get confirmOpsEnabled async => true;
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
    test('screenshots opt-in', () {}, skip: 'pass SCREENSHOTS=true');
    return;
  }
  setUpAll(_loadFonts);

  Future<void> shot(
    WidgetTester tester,
    String name,
    Widget home, {
    void Function(_FakeApiClient)? configure,
    bool biometric = false,
    Future<void> Function(WidgetTester)? act,
  }) async {
    tester.view.physicalSize = const Size(900, 1950);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
    addTearDown(() async => sl.reset());
    final client = _FakeApiClient();
    configure?.call(client);
    sl.registerSingleton<CustomerApiService>(CustomerApiService(client));
    if (biometric) {
      sl.registerSingleton<BiometricLoginService>(_FakeBiometricService());
    }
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
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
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
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final ctx = tester.element(find.byType(MaterialApp));
    await tester.runAsync(() async {
      for (final asset in [
        'assets/images/logo_ydan_biad.png',
        'assets/images/avatar_male.png',
        'assets/images/avatar_female.png',
      ]) {
        try {
          await precacheImage(AssetImage(asset), ctx);
        } catch (_) {}
      }
    });
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    if (act != null) await act(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../screenshots/$name.png'),
    );
  }

  testWidgets('01 home greeting far right bell left', (t) {
    return shot(
      t,
      '01_home_greeting_right',
      Scaffold(body: HomeScreen(onCreateShipment: () {})),
    );
  });

  testWidgets('02 account plain background', (t) {
    return shot(t, '02_account_blurred', const Scaffold(body: ProfileScreen()));
  });

  testWidgets('03 account edit expiry no status card no city district', (t) {
    return shot(
      t,
      '03_account_edit',
      const AccountEditRequestScreen(user: _user),
      configure: (c) => c.failEditRequestStatus = true,
    );
  });

  testWidgets('04 address popup loading', (t) {
    return shot(
      t,
      '04_address_popup_loading',
      const PersonalInfoScreen(user: _user),
      configure: (c) => c.hangAddress = true,
      act: (tester) async {
        await tester.ensureVisible(find.text('تعديل العنوان'));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('تعديل العنوان'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(CircularProgressIndicator), findsWidgets);
      },
    );
  });

  testWidgets('05 terms from register', (t) {
    return shot(
      t,
      '05_terms_register',
      const TermsScreen(requireAgreement: true),
    );
  });

  testWidgets('06 terms from settings end close', (t) {
    return shot(
      t,
      '06_terms_settings_end',
      const TermsScreen(),
      act: (tester) async {
        await tester.tap(find.byType(FloatingActionButton));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 150));
        }
        if (find.byType(FloatingActionButton).evaluate().isNotEmpty) {
          await tester.tap(find.byType(FloatingActionButton));
          for (var i = 0; i < 10; i++) {
            await tester.pump(const Duration(milliseconds: 150));
          }
        }
      },
    );
  });

  testWidgets('07 login fingerprint', (t) {
    return shot(
      t,
      '07_login_fingerprint',
      const LoginScreen(),
      biometric: true,
      act: (tester) async {
        expect(find.text('الشروط والأحكام'), findsNothing);
      },
    );
  });

  testWidgets('08 account biometric toggle', (t) {
    return shot(
      t,
      '08_account_biometric',
      const Scaffold(body: ProfileScreen()),
      biometric: true,
      act: (tester) async {
        await tester.ensureVisible(find.text('الخصوصية والأمان'));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('الخصوصية والأمان'));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.ensureVisible(find.text('استخدام البصمة لتأكيد العمليات'));
        await tester.pump(const Duration(milliseconds: 300));
      },
    );
  });

  testWidgets('09 prices priced only grey info', (t) {
    return shot(t, '09_prices', const PricesScreen());
  });

  testWidgets('10 prices info sheet first explanation only', (t) {
    return shot(
      t,
      '10_prices_info_sheet',
      const PricesScreen(),
      act: (tester) async {
        await tester.tap(find.byIcon(Icons.info_outline));
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 150));
        }
        expect(find.textContaining('هذا ما تدفعه'), findsOneWidget);
        expect(find.textContaining('وهو أيضاً'), findsNothing);
      },
    );
  });

  testWidgets('11 notifications one row', (t) {
    return shot(
      t,
      '11_notifications',
      const NotificationsScreen(),
      act: (tester) async {
        expect(find.textContaining('المخزن'), findsNothing);
        expect(find.byIcon(Icons.done_all), findsNothing);
        expect(find.byIcon(Icons.check), findsNothing);
      },
    );
  });

  testWidgets('12 notifications filter sheet', (t) {
    return shot(
      t,
      '12_notifications_filter',
      const NotificationsScreen(),
      act: (tester) async {
        await tester.tap(find.byIcon(Icons.filter_list));
        await tester.pumpAndSettle();
      },
    );
  });

  testWidgets('13 tracking route and actual status history', (t) {
    return shot(
      t,
      '13_tracking_journey',
      const ShipmentTrackingScreen(initialTrackingNumber: 'YB-DO6YAO'),
      act: (tester) async {
        await tester.ensureVisible(find.text('مسار الشحنة'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('مسار الشحنة'), findsOneWidget);
        expect(find.text('حالة الشحنة'), findsOneWidget);
        expect(find.textContaining('المخزن'), findsNothing);
        expect(find.text('تم إنشاء الشحنة'), findsOneWidget);
        expect(find.text('عند المرسل'), findsWidgets);
        expect(find.text('في طريقها إلى فرع الإرسال'), findsNWidgets(2));
        expect(find.text('عند الموصل'), findsNothing);
        expect(find.text('في فرع الإرسال'), findsWidgets);
        // Future stages show in the route only, never in history:
        // each appears exactly once (route), while reached stages
        // appear in both sections.
        expect(find.text('في الطريق إلى فرع التسليم'), findsOneWidget);
        expect(find.text('تم التسليم'), findsOneWidget);
        expect(find.textContaining('ديسمبر'), findsWidgets);
        final guide = tester.widget<TextButton>(
          find.ancestor(
            of: find.text('شرح الحالات'),
            matching: find.byWidgetPredicate((w) => w is TextButton),
          ),
        );
        expect(
          guide.style?.foregroundColor?.resolve(<WidgetState>{}),
          const Color(0xFF0D9488),
        );
      },
    );
  });

  testWidgets('19 notifications copy code icon', (t) {
    return shot(
      t,
      '19_notifications_copy_code',
      const NotificationsScreen(),
      act: (tester) async {
        expect(find.byIcon(Icons.copy_outlined), findsOneWidget);
        // Copy icon only, beside the code in the body; the
        // code text appears once (no extra card repeating it).
        expect(
          find.textContaining('رمز التحقق عند الاستلام: 123456'),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.done_all), findsNothing);
        // No shipment arrow on the card (Ahmed, 2026-12-30);
        // tapping the card itself opens the shipment.
        expect(find.byIcon(Icons.chevron_right), findsNothing);
      },
    );
  });

  testWidgets('20 tracking codes collapsed', (t) {
    return shot(
      t,
      '20_tracking_codes_collapsed',
      const ShipmentTrackingScreen(initialTrackingNumber: 'YB-DO6YAO'),
      act: (tester) async {
        await tester.ensureVisible(find.text('رموز الشحنة'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('رموز الشحنة'), findsOneWidget);
        expect(find.byIcon(Icons.keyboard_arrow_down), findsWidgets);
        expect(find.textContaining('رقم التتبع:'), findsNothing);
        expect(find.byIcon(Icons.copy_outlined), findsNothing);
      },
    );
  });

  testWidgets('21 tracking codes expanded', (t) {
    return shot(
      t,
      '21_tracking_codes_expanded',
      const ShipmentTrackingScreen(initialTrackingNumber: 'YB-DO6YAO'),
      act: (tester) async {
        await tester.ensureVisible(find.text('رموز الشحنة'));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.text('رموز الشحنة'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.textContaining('رقم التتبع: YB-DO6YAO'), findsOneWidget);
        expect(
          find.textContaining('رمز التحقق عند الاستلام: 123456'),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.copy_outlined), findsNWidgets(2));
        expect(find.byIcon(Icons.keyboard_arrow_up), findsWidgets);
      },
    );
  });

  Future<void> searchRecipient(WidgetTester tester) async {
    await tester.enterText(find.byType(TextFormField).first, '774871117');
    await tester.tap(find.text('بحث'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  testWidgets('14 recipient autofill popup', (t) {
    return shot(
      t,
      '14_recipient_autofill_popup',
      const ShipmentWizardScreen(),
      act: searchRecipient,
    );
  });

  testWidgets('18 shipment details price list row option 3', (t) {
    return shot(
      t,
      '18_shipment_details_prices_row',
      Scaffold(
        appBar: AppBar(title: const Text('طلب شحنة جديدة')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              ShipmentDetailsStep(
                parcels: const [Parcel(id: 1)],
                onAddParcel: () {},
                onParcelChanged: (_, _) {},
                onRemoveParcel: (_) {},
                onShowPrices: () {},
              ),
              const SizedBox(height: 24),
              WizardNavButtons(
                nextLabel: 'التالي',
                onNext: () {},
                onBack: () {},
              ),
            ],
          ),
        ),
      ),
      act: (tester) async {
        expect(find.text('قائمة أسعار الشحن'), findsOneWidget);
        expect(find.text('لمعرفة قائمة الأسعار'), findsNothing);
        expect(find.byIcon(Icons.receipt_long_outlined), findsOneWidget);
      },
    );
  });

  testWidgets('15 recipient not found banner', (t) {
    return shot(
      t,
      '15_recipient_not_found_banner',
      const ShipmentWizardScreen(),
      configure: (c) => c.recipientFound = false,
      act: (tester) async {
        await searchRecipient(tester);
        expect(find.text('الرقم غير مسجل'), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
      },
    );
  });
}

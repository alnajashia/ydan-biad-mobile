// Approval screenshot (Ahmed, 2026-12-31): prices screen
// without the «مدينتك» card below the search field; his city
// stays first/highlighted in the list. Opt-in only:
//   flutter test --dart-define=SCREENSHOTS=true \
//     --update-goldens test/prices_no_my_city_card_screenshot_test.dart
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/screens/prices_screen.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

const _enabled = bool.fromEnvironment('SCREENSHOTS');

class _FakeApiClient implements ApiClient {
  final Map<String, Object? Function()> handlers = {};
  void on(String path, Object? Function() fn) => handlers[path] = fn;
  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) async => handlers[path]!();
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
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

  testWidgets('prices without my-city card', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
    final client = _FakeApiClient();
    client.on(
      '/customer/profile',
      () => {
        'customer': {'city_id': 2, 'district_id': 20},
      },
    );
    client.on(
      '/customer/addresses',
      () => {
        'data': {
          'id': 1,
          'city_id': 2,
          'district_id': 20,
          'address_line': 'حي',
        },
      },
    );
    client.on(
      '/customer/reference/cities',
      () => {
        'data': [
          {
            'id': 1,
            'name_ar': 'أمانة العاصمة',
            'delivery_price': 400,
            'districts': [
              {'id': 10, 'city_id': 1, 'name_ar': 'بني الحارث'},
            ],
          },
          {
            'id': 2,
            'name_ar': 'تعز',
            'delivery_price': 350,
            'districts': [
              {
                'id': 20,
                'city_id': 2,
                'name_ar': 'القاهرة',
                'delivery_price': 350,
              },
            ],
          },
        ],
      },
    );
    client.on(
      '/customer/reference/prices',
      () => {
        'data': [
          {
            'source_city_id': 1,
            'destination_city_id': 2,
            'source_city': {'name_ar': 'أمانة العاصمة'},
            'destination_city': {'name_ar': 'تعز'},
            'price_per_kg': 1000,
          },
        ],
      },
    );
    sl.registerSingleton<CustomerApiService>(CustomerApiService(client));

    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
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
        home: const PricesScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('مدينتك:'), findsNothing);
    // His city first, above the capital.
    expect(
      tester.getTopLeft(find.text('تعز').first).dy,
      lessThan(tester.getTopLeft(find.text('أمانة العاصمة').first).dy),
    );
    await expectLater(
      find.byType(PricesScreen),
      matchesGoldenFile(
        '../../../prices-no-my-city-card-screenshots/1-الأسعار-بدون-كارد-مدينتك.png',
      ),
    );
  });
}

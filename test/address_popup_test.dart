import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad/features/profile/presentation/screens/personal_info_screen.dart';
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

void main() {
  testWidgets('edit address opens prefilled popup, تعديل saves directly, '
      'no separate screen and no المنزل', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
    addTearDown(() async => sl.reset());
    final client = _FakeApiClient();
    var line = 'بيت المعصوب';
    client.on(
      'GET',
      '/customer/reference/cities',
      (_) => {
        'data': [
          {
            'id': 3,
            'name_ar': 'أمانة العاصمة',
            'districts': [
              {'id': 7, 'city_id': 3, 'name_ar': 'بني الحارث'},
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
        home: const PersonalInfoScreen(
          user: AppUser(
            id: 9,
            fullName: 'عميل جديد',
            phone: '771234567',
            cityId: 3,
            districtId: 7,
          ),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('بيت المعصوب'), findsOneWidget);
    await tester.ensureVisible(find.text('تعديل العنوان'));
    await tester.tap(find.text('تعديل العنوان'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // Popup prefilled with the current address, no المنزل.
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('المنزل'), findsNothing);
    expect(find.text('بيت المعصوب'), findsOneWidget);
    expect(find.text('أمانة العاصمة'), findsWidgets);
    expect(find.text('بني الحارث'), findsWidgets);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'بيت المعصوب'),
      'حي جديد',
    );
    await tester.pump();
    await tester.tap(find.text('تعديل'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(AlertDialog), findsNothing);
    final posts = client.calls.where((c) => c.$1 == 'POST').toList();
    expect(posts, hasLength(1));
    expect((posts.single.$3 as Map)['address_line'], 'حي جديد');
    expect(find.textContaining('حي جديد'), findsOneWidget);
  });
}

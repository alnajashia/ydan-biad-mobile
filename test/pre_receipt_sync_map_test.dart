import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/features/shipment_lifecycle/domain/entities/shipment_draft.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/screens/map_picker_screen.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

class _FakeApiClient implements ApiClient {
  final Map<String, Object? Function()> handlers = {};
  final List<String> gets = [];

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) async {
    gets.add(path);
    return handlers[path]!();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  group('pre-receipt nulls (Ahmed: no fabricated branch/weight/price)', () {
    test(
      'null sender branch, weight and price stay null with plain labels',
      () {
        final s = RemoteShipment.fromJson({
          'id': 1,
          'tracking_number': 'YB-1',
          'status': 'awaiting_pickup',
          'recipient_name': 'محمد',
          'recipient_phone': '771234567',
          'sender_branch': null,
          'receiver_branch': {'id': 2, 'name': 'فرع تعز'},
          'total_weight': null,
          'total_price': null,
          'parcels': [
            {'type_code': 'parcel', 'description': '', 'weight': null},
          ],
        });
        expect(s.senderBranchName, isNull);
        expect(s.totalWeight, isNull);
        expect(s.totalPrice, isNull);
        expect(s.senderBranchLabel, 'لم تصل إلى فرع الإرسال بعد');
        expect(s.weightLabel, 'لم يوزن بعد');
        expect(s.priceLabel, 'لم يحسب بعد');
        expect(s.routeLabel, contains('لم تصل إلى فرع الإرسال بعد'));
        expect(s.parcels.single.weight, isNull);
        expect(s.parcels.single.toUpdateJson().containsKey('weight'), isFalse);
      },
    );

    test('weighed/priced shipment shows the real values', () {
      final s = RemoteShipment.fromJson({
        'id': 1,
        'tracking_number': 'YB-1',
        'status': 'at_source_branch',
        'recipient_name': 'محمد',
        'recipient_phone': '771234567',
        'sender_branch': {'id': 3, 'name': 'فرع صنعاء'},
        'total_weight': 2.5,
        'total_price': 2500,
      });
      expect(s.senderBranchLabel, 'فرع صنعاء');
      expect(s.weightLabel, '2.50 كجم');
      expect(s.priceLabel, '2,500 ريال');
    });

    test('create-shipment body carries no fabricated weight', () {
      final body = CustomerApiService.buildCreateShipmentBody(
        ShipmentDraft(
          recipientName: 'محمد',
          recipientPhone: '771234567',
          pickupBranch: 'فرع تعز',
          pickupBranchId: 3,
          pickupDate: DateTime(2026, 12, 22),
        ),
      );
      final parcels = body['parcels'] as List;
      expect(parcels.single.containsKey('weight'), isFalse);
    });
  });

  group('reference sync (TTL + dedupe + forced refresh, no polling)', () {
    test(
      'ordinary reads hit TTL cache; force refresh sees new custom type',
      () async {
        final client = _FakeApiClient();
        var approved = false;
        client.handlers['/customer/reference/parcel-types'] = () => {
          'data': [
            {'code': 'parcel', 'name_ar': 'طرد'},
            if (approved) {'code': 'orod', 'name_ar': 'ورود'},
          ],
        };
        final api = CustomerApiService(client);

        final first = await api.getParcelTypes();
        expect(first.map((t) => t.code), ['parcel']);
        await api.getParcelTypes();
        expect(client.gets, hasLength(1), reason: 'TTL cache, no refetch');

        // Admin approves a custom type; a step-entry/resume forced
        // refresh must surface it immediately.
        approved = true;
        final refreshed = await api.getParcelTypes(forceRefresh: true);
        expect(refreshed.map((t) => t.nameAr), contains('ورود'));
        expect(client.gets, hasLength(2));
      },
    );

    test('concurrent reads share one in-flight request', () async {
      final client = _FakeApiClient();
      client.handlers['/customer/reference/branches'] = () => {
        'data': [
          {'id': 1, 'name': 'فرع تعز'},
        ],
      };
      final api = CustomerApiService(client);
      final results = await Future.wait([
        api.getBranches(forceRefresh: true),
        api.getBranches(forceRefresh: true),
      ]);
      expect(results.first.single.name, 'فرع تعز');
      expect(client.gets, hasLength(1));
    });
  });

  testWidgets('map picker shows Arabic loading then failure with retry', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('ar'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: MapPickerScreen(initialAreaName: 'تعز'),
      ),
    );
    await tester.pump();
    expect(find.text('جارٍ تحميل الخريطة…'), findsOneWidget);

    // No tile ever loads in the test environment: the watchdog
    // walks every source (5 × 25s — generous, so a slow network
    // is not churned off the first source like the courier map
    // never is) and lands on the Arabic failure card with a
    // retry, never a silent blank map.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 26));
    }
    expect(
      find.text('تعذر تحميل الخريطة، تحقق من الاتصال بالإنترنت ثم حاول مجدداً'),
      findsOneWidget,
    );
    expect(find.text('إعادة المحاولة'), findsWidgets);
  });
}

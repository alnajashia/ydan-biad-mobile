import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/services/reference_models.dart';
import 'package:ydan_biad/features/shipment_lifecycle/domain/entities/shipment_draft.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/steps/pickup_step.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/steps/recipient_step.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/steps/review_step.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

const _cities = [
  ReferenceCity(
    id: 1,
    nameAr: 'تعز',
    districts: [
      ReferenceDistrict(id: 11, cityId: 1, nameAr: 'المعافر'),
      ReferenceDistrict(id: 12, cityId: 1, nameAr: 'صبر الموادم'),
    ],
  ),
];

ShipmentDraft _draft(PickupMethod method) => ShipmentDraft(
  recipientName: 'محمد عبدالله',
  recipientPhone: '777123456',
  pickupBranch: 'فرع صنعاء - المدينة',
  pickupBranchId: 5,
  pickupMethod: method,
  pickupPerson: 'أحمد',
  pickupAddress: 'شارع جمال',
  pickupCityId: 1,
  pickupDistrictId: 11,
  pickupCityName: 'تعز',
  pickupDistrictName: 'المعافر',
  registeredCityId: 2,
  registeredDistrictId: 21,
  registeredCityName: 'الحديدة',
  pickupDate: DateTime(2026, 12, 20),
  pickupNote: 'اتصل قبل الوصول',
);

Widget _host(Widget child) => MaterialApp(
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

PickupStep _pickupStep(ShipmentDraft draft) {
  final step = PickupStep(
    draft: draft,
    personController: TextEditingController(text: draft.pickupPerson),
    addressController: TextEditingController(text: draft.pickupAddress),
    noteController: TextEditingController(),
    dateController: TextEditingController(text: 'الأحد'),
    onDraftChanged: (_) {},
    onPickDate: () {},
    onPickLocation: () {},
    cities: _cities,
    registeredAddress: 'الحديدة — الحالي',
    senderName: 'أحمد',
    onIamPickupPerson: () {},
  );
  return step;
}

void main() {
  group('create-shipment payload (pickup-assignment contract)', () {
    test('another address sends pickup city/district, no slot, no '
        'sender branch', () {
      final body = CustomerApiService.buildCreateShipmentBody(
        _draft(PickupMethod.anotherAddress),
      );
      expect(body['receiver_branch_id'], 5);
      expect(body['pickup_method'], 'another_address');
      expect(body['pickup_city_id'], 1);
      expect(body['pickup_district_id'], 11);
      expect(body['pickup_date'], '2026-12-20');
      expect(body.containsKey('pickup_slot'), isFalse);
      expect(body.containsKey('sender_branch_id'), isFalse);
    });

    test('registered address sends the registered ids', () {
      final body = CustomerApiService.buildCreateShipmentBody(
        _draft(PickupMethod.savedAddress),
      );
      expect(body['pickup_method'], 'current_address');
      expect(body['pickup_city_id'], 2);
      expect(body['pickup_district_id'], 21);
      expect(body['pickup_date'], '2026-12-20');
      expect(body.containsKey('pickup_slot'), isFalse);
      expect(body.containsKey('sender_branch_id'), isFalse);
    });

    test('branch dropoff sends no date/person/address, only the '
        'registered source city', () {
      final body = CustomerApiService.buildCreateShipmentBody(
        _draft(PickupMethod.dropOffAtBranch),
      );
      expect(body['pickup_method'], 'branch_dropoff');
      expect(body['pickup_city_id'], 2);
      expect(body.containsKey('pickup_district_id'), isFalse);
      expect(body.containsKey('pickup_date'), isFalse);
      expect(body.containsKey('pickup_slot'), isFalse);
      expect(body.containsKey('pickup_person'), isFalse);
      expect(body.containsKey('pickup_address'), isFalse);
      expect(body.containsKey('sender_branch_id'), isFalse);
    });
  });

  group('draft source city', () {
    test('another address prices from the pickup city', () {
      expect(_draft(PickupMethod.anotherAddress).sourceCityName, 'تعز');
    });

    test('registered and dropoff price from the registered city', () {
      expect(_draft(PickupMethod.savedAddress).sourceCityName, 'الحديدة');
      expect(_draft(PickupMethod.dropOffAtBranch).sourceCityName, 'الحديدة');
    });

    test('changing city clears the district', () {
      final changed = _draft(
        PickupMethod.anotherAddress,
      ).copyWith(pickupCityId: 9, clearPickupDistrict: true);
      expect(changed.pickupCityId, 9);
      expect(changed.pickupDistrictId, isNull);
      expect(changed.pickupDistrictName, isNull);
    });
  });

  group('recipient step label', () {
    testWidgets('branch field is «فرع التسليم», never «فرع الإرسال»', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          RecipientStep(
            draft: _draft(PickupMethod.anotherAddress),
            nameController: TextEditingController(),
            phoneController: TextEditingController(),
            altPhoneController: TextEditingController(),
            onBranchChanged: (_) {},
            branches: const [
              ReferenceBranch(id: 5, name: 'فرع صنعاء - المدينة'),
            ],
          ),
        ),
      );
      expect(find.text('فرع التسليم *'), findsOneWidget);
      expect(find.text('فرع الإرسال'), findsNothing);
    });
  });

  group('pickup step per method', () {
    testWidgets('dropoff hides hint, fields, date and note', (tester) async {
      await tester.pumpWidget(
        _host(_pickupStep(_draft(PickupMethod.dropOffAtBranch))),
      );
      expect(find.text('سأسلم الطرد للفرع'), findsOneWidget);
      expect(
        find.text('سيتم إرسال وسيلة نقل إلى العنوان الذي سيتم تسجيله'),
        findsNothing,
      );
      expect(find.text('بيانات الاستلام'), findsNothing);
      expect(find.text('الشخص الموجود عند الاستلام'), findsNothing);
      expect(find.text('التاريخ المطلوب للاستلام'), findsNothing);
      expect(find.text('إضافة (اختياري)'), findsNothing);
      expect(find.text('الفترة الزمنية المناسبة'), findsNothing);
    });

    testWidgets('registered address shows no explanatory hint', (tester) async {
      await tester.pumpWidget(
        _host(_pickupStep(_draft(PickupMethod.savedAddress))),
      );
      expect(
        find.text('سيأتي الموصل إلى عنوانك المسجل لاستلام الشحنة'),
        findsNothing,
      );
      expect(find.text('التاريخ المطلوب للاستلام'), findsOneWidget);
      expect(find.text('الفترة الزمنية المناسبة'), findsNothing);
    });

    testWidgets('another address shows required city/district dropdowns', (
      tester,
    ) async {
      final formKey = GlobalKey<FormState>();
      final draft = _draft(
        PickupMethod.anotherAddress,
      ).copyWith(clearPickupDistrict: true);
      // No city chosen either: rebuild without the pickup ids.
      final noCity = ShipmentDraft(
        pickupMethod: PickupMethod.anotherAddress,
        pickupPerson: draft.pickupPerson,
        pickupAddress: draft.pickupAddress,
      );
      await tester.pumpWidget(
        _host(Form(key: formKey, child: _pickupStep(noCity))),
      );
      expect(find.text('المدينة'), findsOneWidget);
      expect(find.text('المديرية'), findsOneWidget);
      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('اختر المدينة'), findsOneWidget);
      expect(find.text('اختر المديرية'), findsOneWidget);
    });
  });

  group('review step', () {
    testWidgets('shows source/destination cities with the price hint', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          ReviewStep(
            draft: _draft(PickupMethod.dropOffAtBranch),
            dateLabel: 'الأحد',
            destinationCityName: 'صنعاء',
          ),
        ),
      );
      expect(find.text('مدينة المصدر'), findsOneWidget);
      expect(find.text('الحديدة'), findsOneWidget);
      expect(find.text('مدينة الوجهة'), findsOneWidget);
      // صنعاء also reads as the governorate row above.
      expect(find.text('صنعاء'), findsWidgets);
      // Price-cities explanation sits behind the info icon,
      // never as visible text under the rows (Ahmed, 2026-12-29).
      expect(
        find.textContaining('يحسب السعر بعد الوزن الفعلي من هاتين المدينتين'),
        findsNothing,
      );
      await tester.tap(find.byIcon(Icons.info_outline));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('يحسب السعر بعد الوزن الفعلي من هاتين المدينتين'),
        findsOneWidget,
      );
      expect(find.textContaining('غيّر عنوانك من «العنوان»'), findsOneWidget);
      await tester.tap(find.text('حسناً'));
      await tester.pumpAndSettle();
      // Pre-receipt: no sender branch / weight / price yet.
      expect(find.text('لم تصل إلى فرع الإرسال بعد'), findsOneWidget);
      expect(find.text('لم يوزن بعد'), findsOneWidget);
      expect(find.text('لم يحسب بعد'), findsOneWidget);
      // Dropoff: no appointment row.
      expect(find.text('الموعد'), findsNothing);
    });

    testWidgets('home pickup keeps the appointment row, date only', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          ReviewStep(
            draft: _draft(PickupMethod.anotherAddress),
            dateLabel: 'الأحد 20 ديسمبر',
            destinationCityName: 'صنعاء',
          ),
        ),
      );
      expect(find.text('الموعد'), findsOneWidget);
      expect(find.text('الأحد 20 ديسمبر'), findsOneWidget);
      expect(find.text('تعز'), findsOneWidget);
    });
  });
}

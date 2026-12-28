import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/core/errors/error_model.dart';
import 'package:ydan_biad/core/errors/exceptions.dart';
import 'package:ydan_biad/core/errors/failure_mapper.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/services/reference_models.dart';
import 'package:ydan_biad/features/shipment_lifecycle/domain/entities/shipment_draft.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/steps/recipient_step.dart';
import 'package:ydan_biad/features/tracking/presentation/screens/edit_shipment_screen.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

/// Same-district rule (Ahmed, 2026-12-27): the delivery branch
/// («فرع التسليم») may not sit in the pickup district itself.
/// The branch is chosen in step 1 before the pickup district is
/// known, so: the dropdown marks/blocks the same-district branch
/// once the pickup district is known, returning to step 1 shows
/// the block, edit-shipment behaves the same, and a server
/// `receiver_branch_id` refusal is shown in plain words.

const _branches = [
  ReferenceBranch(id: 1, name: 'فرع تعز المدينة', cityId: 5, districtId: 62),
  ReferenceBranch(id: 2, name: 'فرع أمانة العاصمة', cityId: 2, districtId: 9),
  ReferenceBranch(id: 3, name: 'فرع بلا مديرية', cityId: 2),
];

Widget _editHost(Widget child) => MaterialApp(
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: child,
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

RecipientStep _step(ShipmentDraft draft) => RecipientStep(
  draft: draft,
  nameController: TextEditingController(text: draft.recipientName),
  phoneController: TextEditingController(text: draft.recipientPhone),
  altPhoneController: TextEditingController(),
  onBranchChanged: (_) {},
  branches: _branches,
  onRetryBranches: () {},
);

class _UnusedApiClient implements ApiClient {
  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();

  @override
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
    String? idempotencyKey,
  }) => throw UnimplementedError();

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();

  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();

  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();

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
  }) => throw UnimplementedError();
}

class _FakeApi extends CustomerApiService {
  _FakeApi() : super(_UnusedApiClient());

  @override
  Future<List<ReferenceBranch>> getBranches({
    bool forceRefresh = false,
  }) async => _branches;

  @override
  Future<SavedAddress?> getAddress() async => const SavedAddress(
    id: 1,
    label: 'المنزل',
    cityId: 5,
    districtId: 62,
    addressLine: 'حي الجمهوري',
  );

  @override
  Future<CustomerProfile> getProfile() async =>
      const CustomerProfile(cityId: 5, districtId: 62);
}

void main() {
  group('branch payload district', () {
    test('parses district_id flat and nested, round-trips cache', () {
      final flat = ReferenceBranch.fromJson({
        'id': 1,
        'name': 'فرع تعز المدينة',
        'city_id': 5,
        'district_id': 62,
        'city': {'id': 5, 'name_ar': 'تعز'},
        'district': {'id': 62, 'city_id': 5, 'name_ar': 'ماوية'},
      });
      expect(flat.cityId, 5);
      expect(flat.districtId, 62);
      expect(flat.districtName, 'ماوية');
      expect(flat.isInDistrict(62), isTrue);
      expect(flat.isInDistrict(9), isFalse);
      expect(flat.isInDistrict(null), isFalse);

      final cached = ReferenceBranch.fromJson(flat.toJson());
      expect(cached.districtId, 62);
      expect(cached.cityId, 5);

      final noDistrict = ReferenceBranch.fromJson({
        'id': 2,
        'name': 'فرع أمانة العاصمة - المدينة',
        'city_id': 2,
        'district_id': null,
        'district': null,
      });
      expect(noDistrict.districtId, isNull);
      expect(noDistrict.isInDistrict(62), isFalse);
    });
  });

  group('draft effective pickup district', () {
    test('another-address uses the chosen pickup district', () {
      const draft = ShipmentDraft(
        pickupMethod: PickupMethod.anotherAddress,
        pickupDistrictId: 62,
        registeredDistrictId: 9,
        receiverBranchDistrictId: 62,
      );
      expect(draft.effectivePickupDistrictId, 62);
      expect(draft.deliveryBranchInPickupDistrict, isTrue);
    });

    test('saved-address and dropoff use the registered district', () {
      for (final method in [
        PickupMethod.savedAddress,
        PickupMethod.dropOffAtBranch,
      ]) {
        final draft = ShipmentDraft(
          pickupMethod: method,
          pickupDistrictId: 9,
          registeredDistrictId: 62,
          receiverBranchDistrictId: 62,
        );
        expect(draft.effectivePickupDistrictId, 62, reason: '$method');
        expect(draft.deliveryBranchInPickupDistrict, isTrue);
      }
    });

    test('unknown pickup district never blocks (step 1 first)', () {
      const draft = ShipmentDraft(
        pickupMethod: PickupMethod.anotherAddress,
        registeredDistrictId: 62,
        receiverBranchDistrictId: 62,
      );
      expect(draft.effectivePickupDistrictId, isNull);
      expect(draft.deliveryBranchInPickupDistrict, isFalse);
    });

    test('branch in another district is fine', () {
      const draft = ShipmentDraft(
        pickupMethod: PickupMethod.anotherAddress,
        pickupDistrictId: 62,
        receiverBranchDistrictId: 9,
      );
      expect(draft.deliveryBranchInPickupDistrict, isFalse);
    });
  });

  group('recipient step dropdown', () {
    testWidgets('same-district branch is marked and unchoosable once '
        'the pickup district is known', (tester) async {
      const draft = ShipmentDraft(
        recipientName: 'محمد عبدالله',
        recipientPhone: '777123456',
        pickupMethod: PickupMethod.anotherAddress,
        pickupDistrictId: 62,
      );
      await tester.pumpWidget(_host(Form(child: _step(draft))));
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'فرع تعز المدينة — في مديرية الاستلام نفسها، لا يمكن اختياره',
        ),
        findsOneWidget,
      );
      final items = tester
          .widgetList<DropdownMenuItem<String>>(
            find.byType(DropdownMenuItem<String>),
          )
          .toList();
      final blocked = items.where((i) => i.value == 'فرع تعز المدينة');
      expect(blocked, isNotEmpty);
      expect(blocked.every((i) => !i.enabled), isTrue);
      final allowed = items.where((i) => i.value == 'فرع أمانة العاصمة');
      expect(allowed.every((i) => i.enabled), isTrue);
      // A branch with no district assigned is never blocked.
      final unknown = items.where((i) => i.value == 'فرع بلا مديرية');
      expect(unknown.every((i) => i.enabled), isTrue);
    });

    testWidgets('returning to step 1 after pickup was chosen in the '
        'branch district shows the block and fails validation', (tester) async {
      const draft = ShipmentDraft(
        recipientName: 'محمد عبدالله',
        recipientPhone: '777123456',
        pickupBranch: 'فرع تعز المدينة',
        pickupBranchId: 1,
        receiverBranchDistrictId: 62,
        pickupMethod: PickupMethod.savedAddress,
        registeredDistrictId: 62,
      );
      final formKey = GlobalKey<FormState>();
      await tester.pumpWidget(_host(Form(key: formKey, child: _step(draft))));
      // The reason is visible at once, before any validation.
      expect(find.text(sameDistrictDeliveryBranchMessage), findsOneWidget);
      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text(sameDistrictDeliveryBranchMessage), findsWidgets);
    });

    testWidgets('branch in another district validates', (tester) async {
      const draft = ShipmentDraft(
        recipientName: 'محمد عبدالله',
        recipientPhone: '777123456',
        pickupBranch: 'فرع أمانة العاصمة',
        pickupBranchId: 2,
        receiverBranchDistrictId: 9,
        pickupMethod: PickupMethod.anotherAddress,
        pickupDistrictId: 62,
      );
      final formKey = GlobalKey<FormState>();
      await tester.pumpWidget(_host(Form(key: formKey, child: _step(draft))));
      expect(find.text(sameDistrictDeliveryBranchMessage), findsNothing);
      expect(formKey.currentState!.validate(), isTrue);
    });
  });

  group('edit shipment', () {
    setUp(() async {
      await sl.reset();
      sl.registerSingleton<CustomerApiService>(_FakeApi());
    });
    tearDown(() async => sl.reset());

    testWidgets('same-district delivery branch is blocked with the '
        'reason and cannot validate', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _editHost(
          const EditShipmentScreen(
            shipment: RemoteShipment(
              id: 7,
              trackingNumber: 'YD-7',
              status: 'awaiting_pickup',
              recipientName: 'محمد عبدالله',
              recipientPhone: '777123456',
              receiverBranchId: 1,
              receiverBranchName: 'فرع تعز المدينة',
              pickupMethod: 'another_address',
              pickupCityId: 5,
              pickupDistrictId: 62,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(sameDistrictDeliveryBranchMessage), findsOneWidget);
      final form = tester.state<FormState>(find.byType(Form));
      expect(form.validate(), isFalse);
      await tester.pump();
      expect(find.text(sameDistrictDeliveryBranchMessage), findsWidgets);

      // The blocked branch is marked in the dropdown itself.
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'فرع تعز المدينة — في مديرية الاستلام نفسها، لا يمكن اختياره',
        ),
        findsWidgets,
      );
      final items = tester
          .widgetList<DropdownMenuItem<int>>(find.byType(DropdownMenuItem<int>))
          .toList();
      expect(items.where((i) => i.value == 1).every((i) => !i.enabled), isTrue);
      expect(items.where((i) => i.value == 2).every((i) => i.enabled), isTrue);
    });

    testWidgets('dropoff shipment uses the registered district', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _editHost(
          const EditShipmentScreen(
            shipment: RemoteShipment(
              id: 8,
              trackingNumber: 'YD-8',
              status: 'awaiting_pickup',
              recipientName: 'محمد عبدالله',
              recipientPhone: '777123456',
              receiverBranchId: 1,
              receiverBranchName: 'فرع تعز المدينة',
              pickupMethod: 'branch_dropoff',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(sameDistrictDeliveryBranchMessage), findsOneWidget);
    });
  });

  group('server validation error', () {
    test('English receiver_branch_id same-district error is shown '
        'in plain Arabic, never raw', () {
      final failure = mapExceptionToFailure(
        ValidationException(
          const ErrorModel(
            statusCode: 422,
            message: 'The given data was invalid.',
            fieldErrors: {
              'receiver_branch_id': [
                'The receiver branch must not be in the same district '
                    'as the pickup district.',
              ],
            },
          ),
        ),
      );
      expect(failure.message, sameDistrictDeliveryBranchMessage);
      expect(
        failure.firstErrorFor('receiver_branch_id'),
        sameDistrictDeliveryBranchMessage,
      );
    });

    test('Arabic backend wording is normalized to the approved text', () {
      final failure = mapExceptionToFailure(
        ValidationException(
          const ErrorModel(
            statusCode: 422,
            message: 'البيانات غير صحيحة',
            fieldErrors: {
              'receiver_branch_id': [
                'لا يمكن أن يكون فرع التسليم في نفس المديرية التي سيتم الاستلام منها',
              ],
            },
          ),
        ),
      );
      expect(failure.message, sameDistrictDeliveryBranchMessage);
    });

    test('other receiver_branch_id errors stay plain, not raw', () {
      final failure = mapExceptionToFailure(
        ValidationException(
          const ErrorModel(
            statusCode: 422,
            message: 'The given data was invalid.',
            fieldErrors: {
              'receiver_branch_id': [
                'The selected receiver branch is invalid.',
              ],
            },
          ),
        ),
      );
      expect(failure.message, 'تحقق من فرع التسليم المختار، أو اختر فرعاً آخر');
      expect(failure.message, isNot(contains('receiver_branch_id')));
    });
  });
}

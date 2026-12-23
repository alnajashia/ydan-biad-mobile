import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/widgets/pickup_person_id_hint.dart';
import 'package:ydan_biad/features/shipment_lifecycle/domain/entities/shipment_draft.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/steps/pickup_step.dart';
import 'package:ydan_biad/features/tracking/presentation/screens/edit_shipment_screen.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

const _arHint =
    'تنبيه: يجب أن يكون الشخص الموجود عند الاستلام بنفس الاسم المدوّن في البطاقة.';
const _enHint =
    'Note: The person present at pickup must have the same name as '
    'shown on their ID card.';

Widget _host(
  Widget child, {
  Locale locale = const Locale('ar'),
  bool scroll = true,
}) => MaterialApp(
  locale: locale,
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  // A full screen brings its own Scaffold + scroll view; wrapping
  // it in another scroll view gives it infinite height.
  home: scroll ? Scaffold(body: SingleChildScrollView(child: child)) : child,
);

PickupStep _pickupStep(PickupMethod method) => PickupStep(
  draft: ShipmentDraft(pickupMethod: method, pickupPerson: 'أحمد'),
  personController: TextEditingController(text: 'أحمد'),
  addressController: TextEditingController(),
  noteController: TextEditingController(),
  dateController: TextEditingController(text: 'الأحد'),
  onDraftChanged: (_) {},
  onPickDate: () {},
  onPickLocation: () {},
  senderName: 'أحمد',
  onIamPickupPerson: () {},
);

void main() {
  group('pickup-person ID-card hint (item 4)', () {
    testWidgets('shows in Arabic under the pickup person on the '
        'another-address method', (tester) async {
      await tester.pumpWidget(_host(_pickupStep(PickupMethod.anotherAddress)));
      expect(find.byType(PickupPersonIdHint), findsOneWidget);
      expect(find.text(_arHint), findsOneWidget);
    });

    testWidgets('shows in Arabic on the saved-address method', (tester) async {
      await tester.pumpWidget(_host(_pickupStep(PickupMethod.savedAddress)));
      expect(find.text(_arHint), findsOneWidget);
    });

    testWidgets('shows in English when the interface is English', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          _pickupStep(PickupMethod.anotherAddress),
          locale: const Locale('en'),
        ),
      );
      expect(find.text(_enHint), findsOneWidget);
      expect(find.text(_arHint), findsNothing);
    });

    testWidgets('branch dropoff asks for no pickup person, so the '
        'hint stays hidden with the rest of the form', (tester) async {
      await tester.pumpWidget(_host(_pickupStep(PickupMethod.dropOffAtBranch)));
      expect(find.byType(PickupPersonIdHint), findsNothing);
      expect(find.text(_arHint), findsNothing);
    });

    testWidgets('shows on the edit-shipment screen, which edits the '
        'same pickup person and date', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _host(
          const EditShipmentScreen(
            shipment: RemoteShipment(
              id: 1,
              trackingNumber: 'YD-1',
              status: 'awaiting_pickup',
              recipientName: 'محمد عبدالله',
              recipientPhone: '777123456',
              pickupMethod: 'another_address',
              pickupPerson: 'أحمد',
              pickupAddress: 'شارع جمال',
            ),
          ),
          scroll: false,
        ),
      );
      expect(find.byType(PickupPersonIdHint), findsOneWidget);
      expect(find.text(_arHint), findsOneWidget);
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/services/reference_models.dart';
import 'package:ydan_biad/features/shipment_lifecycle/domain/entities/shipment_draft.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/steps/recipient_step.dart';
import 'package:ydan_biad/features/tracking/presentation/screens/edit_shipment_screen.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

/// «فرع التسليم» mandatory (Ahmed, 2026-12-27): no default branch,
/// step 1 cannot validate without a choice in any branches state,
/// and a legacy shipment without one cannot be saved on edit.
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

RecipientStep _step({
  ShipmentDraft draft = const ShipmentDraft(
    recipientName: 'محمد عبدالله',
    recipientPhone: '777123456',
  ),
  List<ReferenceBranch> branches = const [
    ReferenceBranch(id: 5, name: 'فرع صنعاء - المدينة'),
  ],
  bool loading = false,
  String? error,
}) => RecipientStep(
  draft: draft,
  nameController: TextEditingController(text: draft.recipientName),
  phoneController: TextEditingController(text: draft.recipientPhone),
  altPhoneController: TextEditingController(),
  onBranchChanged: (_) {},
  branches: branches,
  branchesLoading: loading,
  branchesError: error,
  onRetryBranches: () {},
);

void main() {
  test('a fresh draft has no delivery branch chosen for the customer', () {
    const draft = ShipmentDraft();
    expect(draft.pickupBranch, isEmpty);
    expect(draft.pickupBranchId, isNull);
  });

  testWidgets('step 1 does not validate until a delivery branch is '
      'chosen', (tester) async {
    final formKey = GlobalKey<FormState>();
    await tester.pumpWidget(_host(Form(key: formKey, child: _step())));
    expect(find.text('فرع التسليم *'), findsOneWidget);
    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('اختر فرع التسليم'), findsOneWidget);
  });

  testWidgets('step 1 validates once a delivery branch is chosen', (
    tester,
  ) async {
    final formKey = GlobalKey<FormState>();
    await tester.pumpWidget(
      _host(
        Form(
          key: formKey,
          child: _step(
            draft: const ShipmentDraft(
              recipientName: 'محمد عبدالله',
              recipientPhone: '777123456',
              pickupBranch: 'فرع صنعاء - المدينة',
              pickupBranchId: 5,
            ),
          ),
        ),
      ),
    );
    expect(formKey.currentState!.validate(), isTrue);
  });

  testWidgets('loading, error and empty branch states still block '
      'validation', (tester) async {
    for (final step in [
      _step(branches: const [], loading: true),
      _step(branches: const [], error: 'تعذر تحميل الفروع'),
      _step(branches: const []),
    ]) {
      final formKey = GlobalKey<FormState>();
      await tester.pumpWidget(_host(Form(key: formKey, child: step)));
      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('اختر فرع التسليم'), findsOneWidget);
    }
    expect(
      find.text('لا توجد فروع تسليم متاحة حالياً، حاول مجدداً'),
      findsOneWidget,
    );
  });

  testWidgets('edit screen: legacy shipment without a delivery branch '
      'shows the required field and cannot validate', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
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
        home: EditShipmentScreen(
          shipment: RemoteShipment(
            id: 1,
            trackingNumber: 'YD-1',
            status: 'awaiting_pickup',
            recipientName: 'محمد عبدالله',
            recipientPhone: '777123456',
            pickupMethod: 'another_address',
          ),
        ),
      ),
    );
    expect(find.text('فرع التسليم *'), findsOneWidget);
    final form = tester.state<FormState>(find.byType(Form));
    expect(form.validate(), isFalse);
    await tester.pump();
    expect(find.text('اختر فرع التسليم'), findsOneWidget);
  });
}

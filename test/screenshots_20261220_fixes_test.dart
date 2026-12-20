import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/services/reference_models.dart';
import 'package:ydan_biad/core/utils/formatters.dart';
import 'package:ydan_biad/core/widgets/app_button.dart';
import 'package:ydan_biad/features/home/presentation/widgets/shipment_card.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

void main() {
  group('tracking time (item 6)', () {
    test('ISO becomes human Arabic, never raw ISO', () {
      final out = Formatters.arabicDateTime('2026-12-20T18:31:55+00:00');
      expect(out, contains('20 ديسمبر 2026'));
      expect(out, isNot(contains('T')));
      expect(out, isNot(contains('+00:00')));
      expect(out, matches(RegExp(r'(صباحاً|مساءً)$')));
    });
    test('empty stays empty', () {
      expect(Formatters.arabicDateTime(null), '');
      expect(Formatters.arabicDateTime(''), '');
    });
  });

  test('un-cancel event reads أقرت الشحنة (item 7)', () {
    final e = RemoteTrackingEvent.fromJson({
      'id': 1,
      'status': 'awaiting_pickup',
      'title': 'ألغي إلغاء الشحنة',
      'occurred_at': '2026-12-20T18:31:55+00:00',
    });
    expect(e.title, 'أقرت الشحنة');
  });

  test('saved address shows city + district + line (item 4)', () {
    const cities = [
      ReferenceCity(
        id: 1,
        nameAr: 'تعز',
        districts: [ReferenceDistrict(id: 2, cityId: 1, nameAr: 'المعافر')],
      ),
    ];
    const saved = SavedAddress(
      id: 1,
      label: 'المنزل',
      cityId: 1,
      districtId: 2,
      addressLine: 'حي الجمهوري، شارع 26',
    );
    expect(saved.fullAddress(cities), 'تعز - المعافر - حي الجمهوري، شارع 26');
  });

  testWidgets('latest shipment card does not squeeze text (item 8)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ShipmentCard(
            id: 'YD123456',
            route: 'تعز - صنعاء',
            status: 'بانتظار مندوب استلام الشحنة',
          ),
        ),
      ),
    );
    await tester.pump();
    final route = tester.getSize(find.text('تعز - صنعاء'));
    // Route text keeps a real width, not one letter per line.
    expect(route.width, greaterThan(60));
    expect(find.text('بانتظار مندوب استلام الشحنة'), findsOneWidget);
  });

  testWidgets('forward arrow sits at label end in RTL (item 2)', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: AppButton(
              label: 'التالي',
              icon: Icons.arrow_forward,
              onPressed: () {},
            ),
          ),
        ),
      ),
    );
    final icon = tester.getCenter(find.byIcon(Icons.arrow_forward));
    final label = tester.getCenter(find.text('التالي'));
    // End side in Arabic is the left: arrow left of the label,
    // pointing left (auto-mirrored), not on the right.
    expect(icon.dx, lessThan(label.dx));
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/features/auth/presentation/widgets/build_image_field.dart';
import 'package:ydan_biad/features/shipment_lifecycle/domain/entities/parcel.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/steps/shipment_details_step.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

Widget _wrap(Widget child) => MaterialApp(
  locale: const Locale('ar'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: child,
    ),
  ),
);

void main() {
  testWidgets('parcel delete: cancel does nothing, confirm deletes', (
    tester,
  ) async {
    int? removedIndex;
    await tester.pumpWidget(
      _wrap(
        ShipmentDetailsStep(
          parcels: const [Parcel(id: 1), Parcel(id: 2)],
          onAddParcel: () {},
          onParcelChanged: (_, _) {},
          onRemoveParcel: (i) => removedIndex = i,
          onShowPrices: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.text('سيُحذف الطرد نهائياً ولا يمكن التراجع عن ذلك.'),
      findsOneWidget,
    );
    expect(removedIndex, isNull);

    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(removedIndex, isNull);

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف الطرد'));
    await tester.pumpAndSettle();
    expect(removedIndex, 0);
  });

  testWidgets('photo delete: cancel does nothing, confirm deletes', (
    tester,
  ) async {
    var removed = false;
    await tester.pumpWidget(
      _wrap(
        BuildImageField(
          label: 'صورة البطاقة الأمامية',
          fileName: 'id-front.jpg',
          onTap: () {},
          onRemove: () => removed = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.text(
        'ستُحذف الصورة من هذا النموذج نهائياً ولا يمكن التراجع عن ذلك.',
      ),
      findsOneWidget,
    );
    expect(removed, isFalse);

    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(removed, isFalse);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف الصورة').last);
    await tester.pumpAndSettle();
    expect(removed, isTrue);
  });
}

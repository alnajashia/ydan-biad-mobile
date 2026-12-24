import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/screens/map_picker_screen.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

Widget _app() => const MaterialApp(
  locale: Locale('ar'),
  localizationsDelegates: [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: MapPickerScreen(initialAreaName: 'تعز'),
);

void main() {
  test('Google road tiles first, OSM fallback after', () {
    expect(
      MapPickerScreen.tileTemplates.first,
      'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
    );
    expect(MapPickerScreen.tileSubdomains.first, ['0', '1', '2', '3']);
    expect(
      MapPickerScreen.tileTemplates[1],
      contains('tile.openstreetmap.org'),
    );
  });

  testWidgets('fixed centre pin, last area kept while resolving', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pump();
    // Centre pin is an overlay icon, not a map marker layer.
    expect(find.byIcon(Icons.location_on), findsOneWidget);
    expect(find.byType(MarkerLayer), findsNothing);
    expect(find.text('تعز'), findsOneWidget);

    // Drag the map under the pin: no lookup fires during the
    // drag, and the last area name stays instead of flickering
    // to «جارٍ تحديد المنطقة...».
    await tester.drag(find.byType(FlutterMap), const Offset(-120, 0));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('تعز'), findsOneWidget);
    expect(find.text('جارٍ تحديد المنطقة...'), findsNothing);

    // After the debounce the lookup runs (and fails in the test
    // environment); the last known name still stays and confirm
    // is never blocked.
    await tester.pump(MapPickerScreen.resolveDebounce);
    await tester.pump(const Duration(seconds: 7));
    expect(find.text('تعز'), findsOneWidget);
    final confirm = tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text('تأكيد الموقع'),
        matching: find.byType(ElevatedButton),
      ),
    );
    expect(confirm.onPressed, isNotNull);
  });
}

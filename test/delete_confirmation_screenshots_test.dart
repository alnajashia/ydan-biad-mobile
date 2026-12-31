// Approval screenshots for the permanent-deletion confirmation
// popups (parcel + identity photo). Opt-in only:
//   flutter test --dart-define=SCREENSHOTS=true \
//     --update-goldens test/delete_confirmation_screenshots_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/features/auth/presentation/widgets/build_image_field.dart';
import 'package:ydan_biad/features/shipment_lifecycle/domain/entities/parcel.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/steps/shipment_details_step.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

const _enabled = bool.fromEnvironment('SCREENSHOTS');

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

  Future<void> shot(
    WidgetTester tester,
    String name,
    Widget child,
    Finder deleteButton,
  ) async {
    tester.view.physicalSize = const Size(900, 1950);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: child,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../screenshots-delete-confirm/$name.png'),
    );
  }

  testWidgets('parcel delete confirmation', (tester) {
    return shot(
      tester,
      '01_parcel_delete_confirmation',
      ShipmentDetailsStep(
        parcels: const [Parcel(id: 1), Parcel(id: 2)],
        onAddParcel: () {},
        onParcelChanged: (_, _) {},
        onRemoveParcel: (_) {},
        onShowPrices: () {},
      ),
      find.byIcon(Icons.delete_outline).first,
    );
  });

  testWidgets('photo delete confirmation', (tester) {
    return shot(
      tester,
      '02_photo_delete_confirmation',
      BuildImageField(
        label: 'صورة البطاقة الأمامية',
        fileName: 'id-front.jpg',
        onTap: () {},
        onRemove: () {},
      ),
      find.byIcon(Icons.close_rounded),
    );
  });
}

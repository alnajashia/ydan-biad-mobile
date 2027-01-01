// Ahmed 2026-12-31: shipment-history empty state carries the
// shipments-tab package icon, like the tracking empty state.
// Opt-in screenshot:
//   flutter test --dart-define=SCREENSHOTS=true \
//     --update-goldens test/history_empty_icon_screenshot_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/core/widgets/app_states.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

const _enabled = bool.fromEnvironment('SCREENSHOTS');

Future<void> _loadFonts() async {
  for (final path in [
    'assets/fonts/Almarai-Regular.ttf',
    'assets/fonts/Almarai-Bold.ttf',
  ]) {
    final file = File(path);
    if (!file.existsSync()) continue;
    final loader = FontLoader('Almarai')
      ..addFont(
        file.readAsBytes().then((b) => ByteData.sublistView(b)),
      );
    await loader.load();
  }
}

void main() {
  testWidgets('history empty state icon', (tester) async {
    if (!_enabled) return;
    await _loadFonts();
    tester.view.physicalSize = const Size(412 * 2, 760 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('ar'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          appBar: AppBar(title: const Text('سجل الشحنات')),
          body: const AppEmptyView(
            iconAsset: 'assets/icons/nav/package.svg',
            message: 'لا توجد شحنات مطابقة',
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final dir = Directory(
      '${Platform.environment['HOME']}/workspace/'
      'history-empty-icon-screenshots',
    )..createSync(recursive: true);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('${dir.path}/1-سجل-الشحنات-أيقونة-الفراغ.png'),
    );
  });
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/core/widgets/app_bottom_nav.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

/// Ahmed's flat rule (2026-12-29): NO box shadows anywhere in
/// the customer app — not on cards, buttons, or the bottom
/// navigation's selected orange pill. Surfaces separate with
/// flat borders only.
void main() {
  test('no boxShadow / BoxShadow / AppShadows anywhere in lib', () {
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final source = entity.readAsStringSync();
      for (final token in ['boxShadow', 'BoxShadow', 'AppShadows']) {
        if (source.contains(token)) {
          offenders.add('${entity.path}: $token');
        }
      }
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });

  test('theme elevations are all zero (light and dark)', () {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      expect(theme.cardTheme.elevation, 0);
      expect(theme.cardTheme.shadowColor, Colors.transparent);
      expect(theme.dialogTheme.elevation, 0);
      expect(theme.bottomSheetTheme.elevation, 0);
      expect(theme.snackBarTheme.elevation, 0);
      expect(theme.floatingActionButtonTheme.elevation, 0);
      expect(theme.floatingActionButtonTheme.highlightElevation, 0);
      expect(theme.appBarTheme.elevation, 0);
      expect(theme.appBarTheme.scrolledUnderElevation, 0);
      expect(theme.navigationBarTheme.elevation, 0);
      expect(theme.popupMenuTheme.elevation, 0);
      expect(theme.drawerTheme.elevation, 0);
      expect(theme.chipTheme.elevation, 0);
      expect(theme.chipTheme.pressElevation, 0);
      expect(theme.datePickerTheme.elevation, 0);
      final menuElevation = theme.dropdownMenuTheme.menuStyle?.elevation
          ?.resolve(<WidgetState>{});
      expect(menuElevation, 0);
    }
  });

  testWidgets('bottom nav selected pill has no shadow', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          bottomNavigationBar: AppBottomNav(
            currentIndex: 0,
            onTap: (_) {},
            actionIcon: Icons.add_rounded,
            onAction: () {},
          ),
        ),
      ),
    );
    for (final container in tester.widgetList<Container>(
      find.byType(Container),
    )) {
      final decoration = container.decoration;
      if (decoration is BoxDecoration) {
        expect(decoration.boxShadow, anyOf(isNull, isEmpty));
      }
    }
    for (final animated in tester.widgetList<AnimatedContainer>(
      find.byType(AnimatedContainer),
    )) {
      final decoration = animated.decoration;
      if (decoration is BoxDecoration) {
        expect(decoration.boxShadow, anyOf(isNull, isEmpty));
      }
    }
  });
}

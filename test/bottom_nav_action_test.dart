import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/core/widgets/app_bottom_nav.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

Widget _host(AppBottomNav nav, {bool dark = false}) => MaterialApp(
  theme: dark ? AppTheme.dark : AppTheme.light,
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: Scaffold(bottomNavigationBar: nav),
);

void main() {
  testWidgets('separate circular action beside pill bar fires', (tester) async {
    var actions = 0;
    await tester.pumpWidget(
      _host(
        AppBottomNav(
          currentIndex: 0,
          onTap: (_) {},
          actionIcon: Icons.add_rounded,
          onAction: () => actions++,
          badges: const {1: 3},
        ),
      ),
    );
    await tester.pump();
    expect(find.text('+'), findsOneWidget);
    expect(find.text('3'), findsOneWidget); // brand badge
    await tester.tap(find.text('+'));
    expect(actions, 1);
  });

  testWidgets('disabled action (pending) ignores taps, dark badge', (
    tester,
  ) async {
    var actions = 0;
    await tester.pumpWidget(
      _host(
        AppBottomNav(
          currentIndex: 2,
          onTap: (_) {},
          actionIcon: Icons.search,
          actionEnabled: false,
          onAction: () => actions++,
          badges: const {1: 12},
        ),
        dark: true,
      ),
    );
    await tester.pump();
    expect(find.text('9+'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.search), warnIfMissed: false);
    expect(actions, 0);
  });

  testWidgets('account tab has no action button', (tester) async {
    await tester.pumpWidget(
      _host(AppBottomNav(currentIndex: 3, onTap: (_) {})),
    );
    await tester.pump();
    expect(find.text('+'), findsNothing);
    expect(find.byIcon(Icons.search), findsNothing);
    expect(find.text('حسابي'), findsOneWidget);
  });
}

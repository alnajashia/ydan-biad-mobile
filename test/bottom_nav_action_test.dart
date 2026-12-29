import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/theme/app_colors.dart';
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
    expect(find.byKey(const ValueKey('bottom-nav-action-add')), findsOneWidget);
    expect(find.text('3'), findsOneWidget); // brand badge
    await tester.tap(find.byKey(const ValueKey('bottom-nav-action-add')));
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
    await tester.tap(
      find.byKey(const ValueKey('bottom-nav-action-search')),
      warnIfMissed: false,
    );
    expect(actions, 0);
  });

  testWidgets('action far left, tabs far right, label only selected', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        AppBottomNav(
          currentIndex: 0,
          onTap: (_) {},
          actionIcon: Icons.add_rounded,
          onAction: () {},
        ),
      ),
    );
    await tester.pump();
    // Selected tab: filled icon + label; the rest icon only.
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('شحناتي'), findsNothing);
    expect(find.text('تتبع'), findsNothing);
    expect(find.text('حسابي'), findsNothing);
    // Downloaded SVG icons (Phosphor, Tabler account): one
    // per tab, no Material glyphs.
    for (var i = 0; i < 4; i++) {
      expect(find.byKey(ValueKey('bottom-nav-icon-$i')), findsOneWidget);
    }
    expect(find.byType(Icon), findsNothing);
    // Action button at the far left, tabs at the far right.
    final action = tester.getCenter(
      find.byKey(const ValueKey('bottom-nav-action-add')),
    );
    final home = tester.getCenter(
      find.byKey(const ValueKey('bottom-nav-icon-0')),
    );
    expect(action.dx, lessThan(home.dx));
    expect(action.dx, lessThan(80));
    expect(home.dx, greaterThan(600));
    // Small fixed gap between circle and pill (Ahmed), with
    // bigger icons and a smaller selected label.
    final actionRect = tester.getRect(
      find.byKey(const ValueKey('bottom-nav-action-add')),
    );
    final barRect = tester.getRect(
      find.byKey(const ValueKey('bottom-nav-bar')),
    );
    // Action icon is centred in its 64dp circle.
    expect(barRect.left - (actionRect.center.dx + 32), closeTo(10, 0.5));
    expect(
      tester.getSize(find.byKey(const ValueKey('bottom-nav-icon-0'))),
      const Size(27, 27),
    );
    final label = tester.widget<Text>(find.text('الرئيسية'));
    expect(label.style?.fontSize, 13);
  });

  testWidgets('account tab has no action button', (tester) async {
    await tester.pumpWidget(
      _host(AppBottomNav(currentIndex: 3, onTap: (_) {})),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('bottom-nav-action-add')), findsNothing);
    expect(
      find.byKey(const ValueKey('bottom-nav-action-search')),
      findsNothing,
    );
    expect(find.text('حسابي'), findsOneWidget);
  });

  testWidgets('previous-app colours: orange selected, muted rest, orange hover', (tester) async {
    await tester.pumpWidget(_host(AppBottomNav(currentIndex: 0, onTap: (_) {}, actionIcon: Icons.add_rounded, onAction: () {})));
    await tester.pump();
    final label = tester.widget<Text>(find.text('الرئيسية'));
    expect(label.style?.color, AppColors.primary);
    expect(tester.widgetList<InkWell>(find.byType(InkWell)).any((w)=>w.hoverColor==AppColors.primary.withValues(alpha: 0.08)), isTrue);
  });
}

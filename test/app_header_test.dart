import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/core/widgets/app_header.dart';

/// Ahmed's header rule (2026-12-29): every screen header is ONE
/// row — back at the start (right in Arabic RTL), title
/// centered, small decorative icon at the far end (left) only
/// when it fits.
void main() {
  Widget rtl(Widget child, {double width = 400}) {
    return MaterialApp(
      theme: AppTheme.light,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    );
  }

  testWidgets('AppHeaderRow: back right, title centered, icon left, '
      'all on one row', (tester) async {
    await tester.pumpWidget(
      rtl(
        const AppHeaderRow(
          title: 'طلب شحنة جديدة',
          endWidget: Icon(Icons.local_shipping_outlined, size: 20),
        ),
      ),
    );

    final back = tester.getCenter(find.byIcon(Icons.arrow_back));
    final title = tester.getCenter(find.text('طلب شحنة جديدة'));
    final icon = tester.getCenter(find.byIcon(Icons.local_shipping_outlined));

    // RTL order: back at the start (right), decorative icon at
    // the far end (left), title between them and truly centered
    // on the 400-wide row inside the 800-wide test surface.
    expect(back.dx, greaterThan(title.dx));
    expect(title.dx, greaterThan(icon.dx));
    expect(title.dx, closeTo(400, 1));
    // One row: same vertical center, no back row above title.
    expect(back.dy, closeTo(title.dy, 1));
    expect(icon.dy, closeTo(title.dy, 1));
  });

  testWidgets('AppHeaderRow: decorative icon removed when crowded', (
    tester,
  ) async {
    await tester.pumpWidget(
      rtl(
        const AppHeaderRow(
          title: 'طلب شحنة جديدة',
          endWidget: Icon(Icons.local_shipping_outlined, size: 20),
        ),
        width: 300,
      ),
    );

    expect(find.byIcon(Icons.local_shipping_outlined), findsNothing);
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    final title = tester.getCenter(find.text('طلب شحنة جديدة'));
    expect(title.dx, closeTo(400, 1));
  });

  testWidgets('AppHeader: AppBar form keeps back, centered title '
      'and small end icon on one row', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            appBar: AppHeader(
              title: 'الأسعار',
              decorativeIcon: Icons.payments_outlined,
            ),
            body: SizedBox.shrink(),
          ),
        ),
      ),
    );

    final back = tester.getCenter(find.byIcon(Icons.arrow_back));
    final title = tester.getCenter(find.text('الأسعار'));
    final icon = tester.getCenter(find.byIcon(Icons.payments_outlined));

    expect(back.dx, greaterThan(title.dx));
    expect(title.dx, greaterThan(icon.dx));
    expect(title.dx, closeTo(400, 1));
    expect(back.dy, closeTo(title.dy, 1));
    expect(icon.dy, closeTo(title.dy, 1));
  });

  testWidgets('AppHeader: tab root has no back, title still centered', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            appBar: AppHeader(title: 'شحناتي', showBack: false),
            body: SizedBox.shrink(),
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.arrow_back), findsNothing);
    final title = tester.getCenter(find.text('شحناتي'));
    expect(title.dx, closeTo(400, 1));
  });
}

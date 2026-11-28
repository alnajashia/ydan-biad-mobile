import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad/app.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/features/theme/theme_injection.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Injection.init();
    registerThemeDependencies(sl);
  });

  testWidgets('App boots into the shipment-request design preview', (
    tester,
  ) async {
    await tester.pumpWidget(const YdanBiadApp());
    await tester.pump();

    expect(find.text('طلب شحنة جديدة'), findsOneWidget);
    expect(find.text('بيانات المستلم'), findsWidgets);
    expect(find.text('التالي'), findsOneWidget);
    expect(find.text('رجوع'), findsOneWidget);
  });
}

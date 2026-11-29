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

  testWidgets('App boots into the register screen (auth feature)', (
    tester,
  ) async {
    await tester.pumpWidget(const YdanBiadApp());
    await tester.pump();

    expect(find.text('إنشاء حساب'), findsWidgets);
    expect(find.text('الاسم'), findsOneWidget);
    expect(find.text('الرقم'), findsOneWidget);
    expect(find.text('كلمة المرور'), findsOneWidget);
    expect(find.text('ذكر'), findsOneWidget);
    expect(find.text('إنثى'), findsOneWidget);
  });
}

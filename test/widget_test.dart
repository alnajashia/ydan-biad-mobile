import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad/app.dart';
import 'package:ydan_biad/core/constants/storage_keys.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/core/storage/cache_helper.dart';
import 'package:ydan_biad/features/auth/auth_injection.dart';
import 'package:ydan_biad/features/locale/locale_injection.dart';
import 'package:ydan_biad/features/theme/theme_injection.dart';

/// In-memory secure storage: the real plugin talks to the OS
/// keystore (libsecret on this host), which never answers inside
/// a widget test's fake-async zone.
class FakeSecureStoragePlatform extends FlutterSecureStoragePlatform {
  final Map<String, String> store = {};

  @override
  Future<void> write({
    required String key,
    required String value,
    required Map<String, String> options,
  }) async => store[key] = value;

  @override
  Future<String?> read({
    required String key,
    required Map<String, String> options,
  }) async => store[key];

  @override
  Future<bool> containsKey({
    required String key,
    required Map<String, String> options,
  }) async => store.containsKey(key);

  @override
  Future<void> delete({
    required String key,
    required Map<String, String> options,
  }) async => store.remove(key);

  @override
  Future<Map<String, String>> readAll({
    required Map<String, String> options,
  }) async => Map.of(store);

  @override
  Future<void> deleteAll({required Map<String, String> options}) async =>
      store.clear();
}

void main() {
  setUp(() async {
    FlutterSecureStoragePlatform.instance = FakeSecureStoragePlatform();
    await sl.reset();
    SharedPreferences.setMockInitialValues({});
    await Injection.init();
    registerThemeDependencies(sl);
    registerLocaleDependencies(sl);
    registerAuthDependencies(sl);
  });

  Future<void> pumpUntilFound(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (finder.evaluate().isNotEmpty) return;
    }
    throw StateError('not found: $finder');
  }

  testWidgets('First launch: onboarding, skip to login, guest enters shell', (
    tester,
  ) async {
    await tester.pumpWidget(const YdanBiadApp());

    // Onboarding is the first thing a fresh install sees.
    await pumpUntilFound(tester, find.text('شحناتك بأمان وسرعة'));
    expect(find.text('تخطي'), findsOneWidget);

    // Skip → login (no saved session in a fresh install).
    await tester.tap(find.text('تخطي'));
    await pumpUntilFound(tester, find.text('المتابعة كضيف'));
    expect(find.text('تسجيل الدخول'), findsWidgets);
    expect(find.text('إنشاء حساب'), findsOneWidget);
    expect(find.text('نسيت كلمة المرور؟'), findsOneWidget);

    // Continue as guest → the shell with his home screen. The
    // forgot-password link made the card taller than the test
    // surface, so scroll the guest button into view first.
    await tester.ensureVisible(find.text('المتابعة كضيف'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('المتابعة كضيف'));
    await pumpUntilFound(tester, find.text('إنشاء شحنة جديدة'));
    expect(find.text('حسابي'), findsOneWidget);
    expect(find.text('مرحباً بك في يد بيد'), findsOneWidget);
  });

  testWidgets('Login opens the registration flow (step 1)', (tester) async {
    // Onboarding already seen on this "device": the login screen
    // is the entry point.
    await sl<CacheHelper>().setBool(StorageKeys.onboardingDone, true);
    await tester.pumpWidget(const YdanBiadApp());
    await pumpUntilFound(tester, find.text('المتابعة كضيف'));

    await tester.tap(find.text('إنشاء حساب'));
    await pumpUntilFound(tester, find.text('الاسم الكامل'));
    expect(
      find.text('رقم الهاتف'),
      findsWidgets,
    ); // login stays under the route
    expect(find.text('كلمة المرور'), findsWidgets);
    expect(find.text('ذكر'), findsOneWidget);
    expect(find.text('أنثى'), findsOneWidget);
    expect(find.text('التالي'), findsOneWidget);
  });
}

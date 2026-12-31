import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/utils/result.dart';
import 'package:ydan_biad/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad/features/auth/domain/entities/phone_verification.dart';
import 'package:ydan_biad/features/auth/domain/entities/registration_data.dart';
import 'package:ydan_biad/features/auth/domain/repositories/auth_repository.dart';
import 'package:ydan_biad/features/auth/domain/usecases/refresh_profile_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/login_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/logout_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/restore_session_usecase.dart';
import 'package:ydan_biad/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:ydan_biad/features/tracking/data/pinned_tracking_store.dart';
import 'package:ydan_biad/features/tracking/presentation/screens/shipment_tracking_screen.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

/// Transport stub: [FakeCustomerApiService] overrides every method it
/// needs, so the client is never actually called.
class _UnusedApiClient implements ApiClient {
  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();

  @override
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
    String? idempotencyKey,
  }) => throw UnimplementedError();

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();

  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();

  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();

  @override
  Future<void> putFileToPresignedUrl(
    String url, {
    required String filePath,
    required Map<String, String> headers,
    CancelToken? cancelToken,
  }) async => throw UnimplementedError('putFileToPresignedUrl');

  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();
}

class FakeCustomerApiService extends CustomerApiService {
  FakeCustomerApiService() : super(_UnusedApiClient());

  /// Shipments returned by the list endpoint, newest first.
  List<RemoteShipment> listShipments = [];

  /// Full shipments (with events) served by the track endpoint.
  Map<String, RemoteShipment> tracked = {};

  bool failList = false;

  @override
  Future<CustomerShipmentsPage> getShipments({
    String? status,
    String? query,
    bool favoritesOnly = false,
    bool incoming = false,
  }) async {
    if (failList) throw Exception('offline');
    return CustomerShipmentsPage(shipments: listShipments, counts: const {});
  }

  @override
  Future<RemoteShipment> trackShipment(String trackingNumber) async {
    final shipment = tracked[trackingNumber.trim()];
    if (shipment == null) throw Exception('not found');
    return shipment;
  }
}

class FakeAuthRepository implements AuthRepository {
  @override
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  }) async =>
      const Success(AppUser(id: 1, fullName: 'أحمد', phone: '771234567'));

  @override
  Future<Result<AppUser>> register(RegistrationData data) async =>
      const Success(AppUser(id: 2, fullName: 'جديد', phone: '770000000'));

  @override
  Future<Result<PhoneCodeSent>> sendPhoneCode(String phone) async =>
      const Success(PhoneCodeSent(retryAfterSeconds: 0, expiresInSeconds: 900));

  @override
  Future<Result<PhoneVerificationToken>> verifyPhoneCode({
    required String phone,
    required String code,
  }) async => const Success(
    PhoneVerificationToken(token: 'test-token', expiresInSeconds: 1800),
  );

  @override
  Future<Result<String?>> forgotPassword({required String phone}) async =>
      const Success(null);

  @override
  Future<Result<String?>> resetPassword({
    required String phone,
    required String code,
    required String password,
  }) async => const Success(null);

  @override
  Future<Result<String?>> changePassword({
    required String currentPassword,
    required String password,
  }) async => const Success(null);

  @override
  Future<Result<void>> logout() async => const Success(null);

  @override
  Future<Result<AppUser?>> restoreSession() async => const Success(null);

  @override
  Future<Result<AppUser?>> refreshCurrentUser() async => const Success(null);
}

RemoteShipment makeShipment(
  String trackingNumber, {
  required String recipientName,
  List<RemoteTrackingEvent> events = const [],
}) => RemoteShipment(
  id: trackingNumber.hashCode.abs(),
  trackingNumber: trackingNumber,
  status: 'in_transit',
  recipientName: recipientName,
  recipientPhone: '771234567',
  senderBranchName: 'فرع المرسل',
  receiverBranchName: 'فرع المستلم',
  pickupPerson: 'شخص الاستلام',
  totalWeight: 2.5,
  parcelsCount: 2,
  trackingEvents: events,
);

void main() {
  late FakeCustomerApiService api;
  late PinnedTrackingStore pinStore;
  late AuthCubit authCubit;

  Future<void> pumpTracking(WidgetTester tester) async {
    // A tall phone-like surface so expanded pinned cards and the
    // actions inside them are laid out without scrolling.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlocProvider<AuthCubit>.value(
        value: authCubit,
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const ShipmentTrackingScreen(),
        ),
      ),
    );
  }

  Future<void> pumpUntilFound(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      try {
        if (finder.evaluate().isNotEmpty) return;
      } catch (_) {
        // Indexing finders throw while there are too few matches.
      }
    }
    throw StateError('not found: $finder');
  }

  Future<void> pumpUntilTileCount(WidgetTester tester, int count) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (tester.widgetList(find.byType(ExpansionTile)).length >= count) {
        return;
      }
    }
    throw StateError('never reached $count pinned cards');
  }

  setUp(() async {
    await sl.reset();
    SharedPreferences.setMockInitialValues({});
    api = FakeCustomerApiService();
    pinStore = PinnedTrackingStore();
    sl.registerSingleton<CustomerApiService>(api);
    sl.registerSingleton<PinnedTrackingStore>(pinStore);
    final repo = FakeAuthRepository();
    authCubit = AuthCubit(
      RestoreSessionUseCase(repo),
      LoginUseCase(repo),
      LogoutUseCase(repo),
      RefreshProfileUseCase(repo),
    );
    await authCubit.login(phone: '771234567', password: 'secret123');
    expect(authCubit.state, isA<AuthAuthenticated>());
  });

  tearDown(() async {
    await authCubit.close();
  });

  group('ShipmentTrackingScreen', () {
    testWidgets('no shipments → exact empty-state message, no sample data', (
      tester,
    ) async {
      api.listShipments = [];
      await pumpTracking(tester);

      await pumpUntilFound(tester, find.text('لا توجد شحنات بعد'));
      expect(find.text('لا توجد شحنات بعد'), findsOneWidget);
      // The old hardcoded sample shipment must never come back.
      expect(find.textContaining('1028'), findsNothing);
      expect(find.text('صنعاء'), findsNothing);
      expect(find.text('تعز'), findsNothing);
      expect(find.text('أحمد محمد'), findsNothing);
      expect(find.text('محمد عبدالله'), findsNothing);
    });

    testWidgets('shipments exist → the latest one shows by default', (
      tester,
    ) async {
      final latest = makeShipment(
        'YB-2002',
        recipientName: 'المستلم الأخير',
        events: const [
          RemoteTrackingEvent(
            id: 1,
            status: 'pending',
            title: 'تم إنشاء الطلب',
            occurredAt: '2026-12-01',
          ),
        ],
      );
      final older = makeShipment('YB-2001', recipientName: 'مستلم أقدم');
      api.listShipments = [latest, older];
      api.tracked = {'YB-2002': latest, 'YB-2001': older};

      await pumpTracking(tester);

      await pumpUntilFound(tester, find.text('رمز الشحنة YB-2002'));
      expect(find.text('المستلم الأخير'), findsOneWidget);
      // «مسار الشحنة» full route + «حالة الشحنة» actual history.
      expect(find.text('حالة الشحنة'), findsOneWidget);
      expect(find.text('مسار الشحنة'), findsOneWidget);
      await tester.ensureVisible(find.text('حالة الشحنة'));
      await tester.pump();
      expect(find.text('تم إنشاء الشحنة'), findsOneWidget);
      expect(find.text('في طريقها إلى فرع التسليم'), findsWidgets);
      expect(find.text('تم التسليم'), findsOneWidget); // route only
      // …and the pin action is offered on the default view.
      expect(find.text('تتبع الشحنة'), findsOneWidget);
      expect(find.textContaining('1028'), findsNothing);
    });

    testWidgets('pinning the shown shipment adds a pinned card', (
      tester,
    ) async {
      final latest = makeShipment('YB-2002', recipientName: 'المستلم الأخير');
      api.listShipments = [latest];
      api.tracked = {'YB-2002': latest};

      await pumpTracking(tester);
      await pumpUntilFound(tester, find.text('تتبع الشحنة'));

      await tester.tap(find.text('تتبع الشحنة'));
      await pumpUntilFound(tester, find.byType(ExpansionTile));

      expect(find.byType(ExpansionTile), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ExpansionTile),
          matching: find.text('YB-2002'),
        ),
        findsOneWidget,
      );
      expect(find.text('إلغاء التتبع'), findsOneWidget);
      expect(pinStore.pins.value, ['YB-2002']);
      // Persisted, not just in memory.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('pinned_tracking_numbers'), ['YB-2002']);
    });

    testWidgets('a second pin stacks below the first pin', (tester) async {
      final first = makeShipment('YB-2002', recipientName: 'المستلم الأخير');
      final second = makeShipment('YB-2001', recipientName: 'مستلم أقدم');
      api.listShipments = [first, second];
      api.tracked = {'YB-2002': first, 'YB-2001': second};

      await pumpTracking(tester);
      await pumpUntilFound(tester, find.text('تتبع الشحنة'));
      await tester.tap(find.text('تتبع الشحنة'));
      await pumpUntilFound(tester, find.byType(ExpansionTile));

      // Find the older shipment through search and pin it too.
      await tester.enterText(find.byType(TextField), 'YB-2001');
      // First search icon is the field's button; the second is
      // the bottom-nav circular search action.
      await tester.tap(find.byIcon(Icons.search).first);
      await pumpUntilFound(tester, find.text('رمز الشحنة YB-2001'));
      await pumpUntilFound(tester, find.text('تتبع الشحنة'));
      await tester.tap(find.text('تتبع الشحنة'));

      await pumpUntilTileCount(tester, 2);
      final tiles = find.byType(ExpansionTile);
      expect(tiles, findsNWidgets(2));
      // Pin order is visual order: first pin on top, second below it.
      expect(
        find.descendant(of: tiles.at(0), matching: find.text('YB-2002')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tiles.at(1), matching: find.text('YB-2001')),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(tiles.at(0)).dy < tester.getTopLeft(tiles.at(1)).dy,
        isTrue,
      );
      expect(pinStore.pins.value, ['YB-2002', 'YB-2001']);
    });

    testWidgets('unpinning removes the card and falls back to the latest', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'pinned_tracking_numbers': ['YB-2002'],
      });
      final latest = makeShipment('YB-2002', recipientName: 'المستلم الأخير');
      api.listShipments = [latest];
      api.tracked = {'YB-2002': latest};

      await pumpTracking(tester);
      await pumpUntilFound(tester, find.byType(ExpansionTile));
      expect(find.text('إلغاء التتبع'), findsOneWidget);

      await tester.ensureVisible(find.text('إلغاء التتبع'));
      await tester.pump();
      await tester.tap(find.text('إلغاء التتبع'));
      await pumpUntilFound(tester, find.text('تتبع الشحنة'));

      expect(find.byType(ExpansionTile), findsNothing);
      expect(pinStore.pins.value, isEmpty);
      // Back to the default view of the latest shipment.
      expect(find.text('رمز الشحنة YB-2002'), findsOneWidget);
    });

    testWidgets('load failure shows a retryable error, never sample data', (
      tester,
    ) async {
      api.failList = true;
      await pumpTracking(tester);

      await pumpUntilFound(tester, find.text('إعادة المحاولة'));
      expect(
        find.text('تعذّر تحميل الشحنات. تحقق من اتصالك وحاول مرة أخرى'),
        findsOneWidget,
      );
      expect(find.textContaining('1028'), findsNothing);

      // Retry recovers once the API is back.
      final latest = makeShipment('YB-2002', recipientName: 'المستلم الأخير');
      api.failList = false;
      api.listShipments = [latest];
      api.tracked = {'YB-2002': latest};
      await tester.tap(find.text('إعادة المحاولة'));
      await pumpUntilFound(tester, find.text('رمز الشحنة YB-2002'));
      expect(find.text('المستلم الأخير'), findsOneWidget);
    });
  });

  group('PinnedTrackingStore', () {
    test('pins persist in pin order across store instances', () async {
      await pinStore.pin('YB-1');
      await pinStore.pin('YB-2');
      await pinStore.pin('YB-1'); // duplicate is a no-op
      expect(pinStore.pins.value, ['YB-1', 'YB-2']);

      final reloaded = PinnedTrackingStore();
      expect(await reloaded.load(), ['YB-1', 'YB-2']);

      await reloaded.unpin('YB-1');
      final again = PinnedTrackingStore();
      expect(await again.load(), ['YB-2']);
    });
  });
}

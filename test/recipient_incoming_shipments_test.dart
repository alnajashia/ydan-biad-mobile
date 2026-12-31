// Ahmed, 2026-12-31: «العميل المستلم لا تظهر الشحنة للمستلم
// أبدا ولا حتى حالتها او مكانها». The history tab now has
// «المرسلة» / «الواردة»; a recipient sees his incoming shipment
// with its status. Screenshot (opt-in):
//   flutter test --dart-define=SCREENSHOTS=true --update-goldens \
//     test/recipient_incoming_shipments_test.dart
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/core/utils/result.dart';
import 'package:ydan_biad/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad/features/auth/domain/entities/phone_verification.dart';
import 'package:ydan_biad/features/auth/domain/entities/registration_data.dart';
import 'package:ydan_biad/features/auth/domain/repositories/auth_repository.dart';
import 'package:ydan_biad/features/auth/domain/usecases/login_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/logout_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/refresh_profile_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/restore_session_usecase.dart';
import 'package:ydan_biad/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:ydan_biad/features/shipment_history/presentation/screens/shipments_history_screen.dart';
import 'package:ydan_biad/features/tracking/data/pinned_tracking_store.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

const _screenshots = bool.fromEnvironment('SCREENSHOTS');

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
  }) async => throw UnimplementedError();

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

class _FakeApi extends CustomerApiService {
  _FakeApi() : super(_UnusedApiClient());

  final List<bool> incomingRequests = [];

  @override
  Future<CustomerShipmentsPage> getShipments({
    String? status,
    String? query,
    bool favoritesOnly = false,
    bool incoming = false,
  }) async {
    incomingRequests.add(incoming);
    if (!incoming) {
      return const CustomerShipmentsPage(shipments: [], counts: {'all': 0});
    }
    return const CustomerShipmentsPage(
      shipments: [
        RemoteShipment(
          id: 42,
          trackingNumber: 'YB-2026-0042',
          status: 'in_transit',
          recipientName: 'أحمد محمد',
          recipientPhone: '771234567',
          senderBranchName: 'فرع الإرسال — صنعاء',
          receiverBranchName: 'فرع التسليم — عدن',
          totalWeight: 2.5,
          totalPrice: 3000,
          parcelsCount: 2,
          isRecipient: true,
          isSender: false,
        ),
      ],
      counts: {'all': 1, 'in_transit': 1},
    );
  }
}

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  }) async =>
      const Success(AppUser(id: 1, fullName: 'أحمد محمد', phone: '771234567'));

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
  late _FakeApi api;
  late AuthCubit authCubit;

  setUpAll(() async {
    if (_screenshots) await _loadFonts();
  });

  setUp(() async {
    await sl.reset();
    SharedPreferences.setMockInitialValues({});
    api = _FakeApi();
    sl.registerSingleton<CustomerApiService>(api);
    sl.registerSingleton<PinnedTrackingStore>(PinnedTrackingStore());
    final repo = _FakeAuthRepository();
    authCubit = AuthCubit(
      RestoreSessionUseCase(repo),
      LoginUseCase(repo),
      LogoutUseCase(repo),
      RefreshProfileUseCase(repo),
    );
    await authCubit.login(phone: '771234567', password: 'secret123');
  });

  tearDown(() async => authCubit.close());

  testWidgets('recipient sees his incoming shipment under «الواردة»', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1950);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlocProvider<AuthCubit>.value(
        value: authCubit,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const ShipmentsHistoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Sent tab first: nothing sent, both tabs visible.
    expect(find.text('المرسلة'), findsOneWidget);
    expect(find.text('الواردة'), findsOneWidget);
    expect(find.text('YB-2026-0042'), findsNothing);

    await tester.tap(find.text('الواردة'));
    await tester.pumpAndSettle();

    expect(api.incomingRequests, contains(true));
    expect(find.text('YB-2026-0042'), findsOneWidget);
    // Nine-status label for in_transit.
    expect(find.textContaining('في طريقها إلى فرع التسليم'), findsWidgets);
    // No sender favorite star on an incoming card.
    expect(find.byIcon(Icons.star_outline_rounded), findsNothing);

    if (_screenshots) {
      await expectLater(
        find.byType(ShipmentsHistoryScreen),
        matchesGoldenFile(
          '${Platform.environment['HOME']}/workspace/'
          'recipient-shipments-screenshots/incoming-tab.png',
        ),
      );
    }
  });
}

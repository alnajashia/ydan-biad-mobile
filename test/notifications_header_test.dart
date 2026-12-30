import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/core/utils/result.dart';
import 'package:ydan_biad/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad/features/auth/domain/repositories/auth_repository.dart';
import 'package:ydan_biad/features/auth/domain/usecases/login_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/logout_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/refresh_profile_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/restore_session_usecase.dart';
import 'package:ydan_biad/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:ydan_biad/features/notifications/domain/entities/app_notification.dart';
import 'package:ydan_biad/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<Result<AppUser?>> refreshCurrentUser() async =>
      const Success<AppUser?>(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeApiClient implements ApiClient {
  final List<String> posts = [];

  @override
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    String? idempotencyKey,
    CancelToken? cancelToken,
  }) async {
    posts.add(path);
    return {'data': null};
  }

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) async => {
    'data': [
      {
        'id': 1,
        'title': 'إشعار اليوم',
        'body': 'نص الإشعار',
        'created_at': DateTime.now().toIso8601String(),
        'is_read': false,
      },
      {
        'id': 2,
        'title': 'إشعار قديم',
        'body': 'نص قديم',
        'created_at': DateTime.now()
            .subtract(const Duration(days: 10))
            .toIso8601String(),
        'is_read': true,
      },
    ],
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'notifications: auto-read on entry, no mark button, period filter',
    (tester) async {
      await sl.reset();
      addTearDown(() async => sl.reset());
      final fakeApi = _FakeApiClient();
      sl.registerSingleton<CustomerApiService>(CustomerApiService(fakeApi));
      final repo = _FakeAuthRepository();
      final auth = AuthCubit(
        RestoreSessionUseCase(repo),
        LoginUseCase(repo),
        LogoutUseCase(repo),
        RefreshProfileUseCase(repo),
      );
      addTearDown(auth.close);

      await tester.pumpWidget(
        BlocProvider<AuthCubit>.value(
          value: auth,
          child: MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const NotificationsScreen(
              notifications: [
                AppNotification(
                  id: 1,
                  title: 'تم إنشاء الشحنة',
                  body: 'نص الإشعار',
                  timeLabel: '2026-12-29',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.bottom, isNull);
      // No mark-all text; icons only, same row as the search.
      expect(find.text('تحديد الكل كمقروء'), findsNothing);
      final searchY = tester.getCenter(find.byType(TextField)).dy;
      expect(
        tester.getCenter(find.byIcon(Icons.refresh)).dy,
        closeTo(searchY, 1),
      );
      // No manual mark-read anywhere: entering marks all read.
      expect(find.byIcon(Icons.done_all), findsNothing);
      expect(find.byIcon(Icons.check), findsNothing);
      expect(fakeApi.posts, contains('/customer/notifications/read-all'));
      expect(
        tester.getCenter(find.byIcon(Icons.filter_list)).dy,
        closeTo(searchY, 1),
      );
      // Search sits right of the two action icons (RTL).
      expect(
        tester.getCenter(find.byType(TextField)).dx,
        greaterThan(tester.getCenter(find.byIcon(Icons.refresh)).dx),
      );
      expect(find.text('إشعار اليوم'), findsOneWidget);
      expect(find.text('إشعار قديم'), findsOneWidget);

      // Filter: آخر يوم hides the 10-day-old notification.
      await tester.tapAt(tester.getCenter(find.byIcon(Icons.filter_list)));
      await tester.pumpAndSettle();
      expect(find.text('آخر يوم'), findsOneWidget);
      expect(find.text('آخر أسبوع'), findsOneWidget);
      expect(find.text('آخر شهر'), findsOneWidget);
      await tester.tap(find.text('آخر يوم'));
      await tester.pumpAndSettle();
      expect(find.text('إشعار اليوم'), findsOneWidget);
      expect(find.text('إشعار قديم'), findsNothing);
    },
  );
}

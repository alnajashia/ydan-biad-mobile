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
import 'package:ydan_biad/core/widgets/app_back_button.dart';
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
        'title': 'تم إنشاء الشحنة',
        'body': 'نص الإشعار',
        'created_at': '2026-12-29T00:00:00Z',
        'is_read': false,
      },
    ],
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('notifications header: back and title, then actions below', (
    tester,
  ) async {
    await sl.reset();
    addTearDown(() async => sl.reset());
    sl.registerSingleton<CustomerApiService>(
      CustomerApiService(_FakeApiClient()),
    );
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
    expect(appBar.actions, isNull);
    expect(appBar.bottom, isNotNull);

    final titleY = tester.getCenter(find.text('الإشعارات')).dy;
    final backY = tester.getCenter(find.byType(AppBackButton)).dy;
    final refreshY = tester.getCenter(find.byIcon(Icons.refresh)).dy;
    final markAllY = tester.getCenter(find.text('تحديد الكل كمقروء')).dy;

    expect(backY, closeTo(titleY, 1));
    expect(refreshY, greaterThan(titleY));
    expect(markAllY, closeTo(refreshY, 1));
  });
}

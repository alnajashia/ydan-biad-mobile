import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/core/theme/app_theme.dart';
import 'package:ydan_biad/core/utils/result.dart';
import 'package:ydan_biad/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad/features/auth/domain/repositories/auth_repository.dart';
import 'package:ydan_biad/features/auth/domain/usecases/login_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/logout_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/refresh_profile_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/restore_session_usecase.dart';
import 'package:ydan_biad/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:ydan_biad/features/home/presentation/screens/home_screen.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<Result<AppUser?>> restoreSession() async => const Success<AppUser?>(
    AppUser(id: 1, fullName: 'معصوب معصوبو', phone: '700000000'),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('home greeting sits at far right, bell far left, slightly smaller', (
    tester,
  ) async {
    await sl.reset();
    addTearDown(() async => sl.reset());
    final repo = _FakeAuthRepository();
    final auth = AuthCubit(
      RestoreSessionUseCase(repo),
      LoginUseCase(repo),
      LogoutUseCase(repo),
      RefreshProfileUseCase(repo),
    );
    addTearDown(auth.close);
    await auth.appStarted();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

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
          home: Scaffold(body: HomeScreen(onCreateShipment: () {})),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    final greeting = find.text('مرحباً معصوب معصوبو');
    expect(greeting, findsOneWidget);
    final widget = tester.widget<Text>(greeting);
    expect(widget.textAlign, TextAlign.right);
    expect(widget.style?.fontSize, 19);

    final greetingRect = tester.getRect(greeting);
    final bellRect = tester.getRect(find.byIcon(Icons.notifications_outlined));
    expect(greetingRect.right, greaterThan(390 - 40));
    expect(bellRect.left, lessThan(40));
    expect(bellRect.right, lessThan(greetingRect.left));
  });
}

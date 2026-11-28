import 'package:dahah/core/domain/connection/network_info.dart';
import 'package:dahah/core/data/connection/network_info_impl.dart';
import 'package:dahah/core/databases/cache/cache_helper.dart';
import 'package:dahah/core/databases/database/db_helper.dart';
import 'package:dahah/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:dahah/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:dahah/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:dahah/features/auth/domain/repositories/auth_repository.dart';
import 'package:dahah/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:dahah/features/auth/domain/usecases/is_logged_in_usecase.dart';
import 'package:dahah/features/auth/domain/usecases/login_user_usecase.dart';
import 'package:dahah/features/auth/domain/usecases/logout_user_usecase.dart';
import 'package:dahah/features/auth/domain/usecases/signin_anonymous_usecase.dart';
import 'package:dahah/features/auth/domain/usecases/signup_user_usecase.dart';
import 'package:dahah/features/auth/domain/usecases/upgrade_anonymous_user_usecase.dart';
import 'package:dahah/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dahah/features/exam/data/datasources/exam_db_data_source.dart';
import 'package:dahah/features/exam/data/datasources/exam_remote_data_source.dart';
import 'package:dahah/features/exam/data/repositories/exam_repository_impl.dart';
import 'package:dahah/features/exam/domain/repositories/exam_repository.dart';
import 'package:dahah/features/exam/domain/usecases/create_exam_usecase.dart';
import 'package:dahah/features/exam/domain/usecases/get_exams_usecase.dart';
import 'package:dahah/features/exam/domain/usecases/sync_pending_exams_usecase.dart';
import 'package:dahah/features/exam/presentation/bloc/exam_bloc.dart';
import 'package:dahah/features/exam/presentation/bloc/quiz_cubit.dart';
import 'package:dahah/features/exam/domain/usecases/get_exam_questions_usecase.dart';
import 'package:dahah/features/onboarding/data/datasources/onboarding_local_data_source.dart';
import 'package:dahah/features/onboarding/data/repositories/onboarding_repository_impl.dart';
import 'package:dahah/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:dahah/features/onboarding/domain/usecases/check_onboarding_usecase.dart';
import 'package:dahah/features/onboarding/domain/usecases/get_onboarding_usecase.dart';
import 'package:dahah/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:dahah/features/profile/data/datasources/profile_db_data_source.dart';
import 'package:dahah/features/profile/data/datasources/profile_local_data_source.dart';
import 'package:dahah/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:dahah/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:dahah/features/profile/domain/repositories/profile_repository.dart';
import 'package:dahah/features/profile/domain/usecases/get_profile_usecase.dart';
import 'package:dahah/features/profile/domain/usecases/update_profile_usecase.dart';
import 'package:dahah/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:dahah/features/theme/data/datasources/theme_local_data_source.dart';
import 'package:dahah/features/theme/data/repositories/theme_repository_impl.dart';
import 'package:dahah/features/theme/domain/repositories/theme_repository.dart';
import 'package:dahah/features/theme/domain/usecases/load_theme_usecase.dart';
import 'package:dahah/features/theme/domain/usecases/set_theme_usecase.dart';
import 'package:dahah/features/theme/domain/usecases/update_custom_theme_usecase.dart';
import 'package:dahah/features/theme/presentation/bloc/theme_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final sl = GetIt.instance;

Future<void> init() async {
  //! Initialize SharedPreferences before anything else
  final cacheHelper = CacheHelper();
  await cacheHelper.init();

  //! Bloc
  sl.registerFactory(
    () => AuthBloc(
      getCurrentUser: sl(),
      loginUser: sl(),
      logoutUser: sl(),
      signupUser: sl(),
      signInUserAnonymous: sl(),
      isLoggedIn: sl(),
      upgradeAnonymousUser: sl(),
    ),
  );
  sl.registerFactory(() => ProfileBloc(getProfile: sl(), updateProfile: sl()));
  sl.registerFactory(
    () => ThemeBloc(loadTheme: sl(), setTheme: sl(), updateTheme: sl()),
  );
  sl.registerFactory(
    () => OnboardingBloc(getOnboarding: sl(), checkOnboarding: sl()),
  );

  sl.registerFactory(() => ExamBloc(createExam: sl(), getExams: sl(), syncPendingExams: sl()));
  sl.registerFactory(
    () => QuizCubit(
      getExamQuestionsUseCase: sl(),
      sharedPreferences: CacheHelper.sharedPreferences,
    ),
  );

  //! Repository
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(remoteDataSource: sl(), localDataSource: sl()),
  );
  sl.registerLazySingleton<ProfileRepository>(
    () => ProfileRepositoryImpl(
      remoteDataSource: sl(),
      dbDataSource: sl(),
      localDataSource: sl(),
    ),
  );
  sl.registerLazySingleton<OnboardingRepository>(
    () => OnboardingRepositoryImpl(localDataSource: sl()),
  );
  sl.registerLazySingleton<ExamRepository>(
    () => ExamRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
      networkInfo: sl(),
    ),
  );
  sl.registerLazySingleton<ThemeRepository>(() => ThemeRepositoryImpl(sl()));
  sl.registerLazySingleton(() => CacheHelper());
  sl.registerLazySingleton<DBHelper>(() => DBHelper.instance);

  //! USECASES
  sl.registerLazySingleton(() => LoadThemeUseCase(sl()));
  sl.registerLazySingleton(() => SetThemeUseCase(sl()));
  sl.registerLazySingleton(() => UpdateCustomThemeUseCase(sl()));

  sl.registerLazySingleton(() => GetCurrentUserUsecase(repository: sl()));
  sl.registerLazySingleton(() => LoginUserUsecase(repository: sl()));
  sl.registerLazySingleton(() => LogoutUserUsecase(repository: sl()));
  sl.registerLazySingleton(() => SignupUserUsecase(repository: sl()));
  sl.registerLazySingleton(
    () => SigninAnonymousUsecase(authRepository: sl(), networkInfo: sl()),
  );
  sl.registerLazySingleton(
    () => UpgradeAnonymousUserUsecase(authRepository: sl(), networkInfo: sl()),
  );
  sl.registerLazySingleton(() => IsLoggedInUsecase(repository: sl()));

  sl.registerLazySingleton(() => CreateExamUsecase(repository: sl(), networkInfo: sl()));
  sl.registerLazySingleton(() => GetExamsUsecase(repository: sl()));
  sl.registerLazySingleton(() => SyncPendingExamsUsecase(repository: sl()));
  sl.registerLazySingleton(() => GetExamQuestionsUseCase(repository: sl()));

  sl.registerLazySingleton(() => GetOnboardingUsecase(repository: sl()));
  sl.registerLazySingleton(() => CheckOnboardingUsecase(repository: sl()));

  sl.registerLazySingleton(
    () => GetProfileUsecase(networkInfo: sl(), repository: sl()),
  );
  sl.registerLazySingleton(
    () => UpdateProfileUsecase(networkInfo: sl(), repository: sl()),
  );

  //! Data Source
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSource(supabase: Supabase.instance.client),
  );
  sl.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSource(cache: sl()),
  );
  sl.registerLazySingleton<ThemeLocalDataSource>(
    () => ThemeLocalDataSource(cache: sl()),
  );
  sl.registerLazySingleton<ExamRemoteDataSource>(
    () => ExamRemoteDataSource(supabase: Supabase.instance.client),
  );
  sl.registerLazySingleton<ExamDbDataSource>(
    () => ExamDbDataSource(db: sl(), supabase: Supabase.instance.client),
  );

  sl.registerLazySingleton<OnboardingLocalDataSource>(
    () => OnboardingLocalDataSource(cache: sl()),
  );
  sl.registerLazySingleton<ProfileDbDataSource>(
    () => ProfileDbDataSource(dbHelper: sl()),
  );
  sl.registerLazySingleton<ProfileRemoteDataSource>(
    () => ProfileRemoteDataSource(supabase: Supabase.instance.client),
  );
  sl.registerLazySingleton<ProfileLocalDataSource>(
    () => ProfileLocalDataSource(cache: sl()),
  );

  //! Core
  sl.registerLazySingleton(() => InternetConnection());

  sl.registerLazySingleton<NetworkInfo>(() => NetworkInfoImpl(sl()));
}

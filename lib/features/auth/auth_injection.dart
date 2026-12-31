import 'package:get_it/get_it.dart';

import '../../core/network/api_client.dart';
import '../../core/storage/cache_helper.dart';
import '../../core/storage/token_storage.dart';
import 'data/datasources/auth_local_data_source.dart';
import 'data/datasources/auth_remote_data_source.dart';
import 'data/repositories/auth_repository_impl.dart';
import 'domain/repositories/auth_repository.dart';
import 'domain/usecases/accept_terms_usecase.dart';
import 'domain/usecases/login_usecase.dart';
import 'domain/usecases/logout_usecase.dart';
import 'domain/usecases/register_usecase.dart';
import 'domain/usecases/refresh_profile_usecase.dart';
import 'domain/usecases/restore_session_usecase.dart';
import 'domain/usecases/send_phone_code_usecase.dart';
import 'domain/usecases/verify_phone_code_usecase.dart';
import 'presentation/cubit/auth_cubit.dart';
import 'presentation/cubit/phone_verification_cubit.dart';
import 'presentation/cubit/register_cubit.dart';

/// Auth feature registrations (called from `main`).
void registerAuthDependencies(GetIt sl) {
  sl.registerLazySingleton(() => AuthRemoteDataSource(sl<ApiClient>()));
  sl.registerLazySingleton(
    () => AuthLocalDataSource(sl<TokenStorage>(), sl<CacheHelper>()),
  );
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(sl(), sl()),
  );
  sl.registerLazySingleton<TermsRepository>(
    () => sl<AuthRepository>() as TermsRepository,
  );
  sl.registerLazySingleton(() => AcceptTermsUseCase(sl()));
  sl.registerLazySingleton(() => LoginUseCase(sl()));
  sl.registerLazySingleton(() => RegisterUseCase(sl()));
  sl.registerLazySingleton(() => SendPhoneCodeUseCase(sl()));
  sl.registerLazySingleton(() => VerifyPhoneCodeUseCase(sl()));
  sl.registerLazySingleton(() => LogoutUseCase(sl()));
  sl.registerLazySingleton(() => RestoreSessionUseCase(sl()));
  sl.registerLazySingleton(() => RefreshProfileUseCase(sl()));
  sl.registerFactory(
    () => AuthCubit(sl(), sl(), sl(), sl(), acceptTerms: sl()),
  );
  sl.registerFactory(() => RegisterCubit(sl()));
  sl.registerFactory(() => PhoneVerificationCubit(sl(), sl()));
}

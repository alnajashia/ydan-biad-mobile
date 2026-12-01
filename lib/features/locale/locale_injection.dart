import 'package:get_it/get_it.dart';

import '../../core/storage/cache_helper.dart';
import 'data/repositories/locale_repository_impl.dart';
import 'domain/repositories/locale_repository.dart';
import 'domain/usecases/load_locale_usecase.dart';
import 'domain/usecases/save_locale_usecase.dart';
import 'presentation/cubit/locale_cubit.dart';

/// Locale feature registrations (called from `main`).
void registerLocaleDependencies(GetIt sl) {
  sl.registerLazySingleton<LocaleRepository>(
    () => LocaleRepositoryImpl(sl<CacheHelper>()),
  );
  sl.registerLazySingleton(() => LoadLocaleUseCase(sl()));
  sl.registerLazySingleton(() => SaveLocaleUseCase(sl()));
  sl.registerFactory(() => LocaleCubit(sl(), sl()));
}

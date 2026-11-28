// import 'package:dahah/features/auth/data/datasources/auth_remote_data_source.dart';
// import 'package:dahah/features/auth/data/repositories/auth_repository_impl.dart';
// import 'package:dahah/features/auth/domain/repositories/auth_repository.dart';
// import 'package:dahah/features/auth/presentation/bloc/auth_bloc.dart';
// import 'package:get_it/get_it.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';

// final sl = GetIt.instance;

// Future<void> setupServiceLocator() async {
//   // Supabase client
//   sl.registerLazySingleton<SupabaseClient>(() => Supabase.instance.client);

//   // Data Source
//   sl.registerLazySingleton<AuthRemoteDataSource>(
//     () => AuthRemoteDataSource(supabase: sl()),
//   );

//   // Repository
//   sl.registerLazySingleton<AuthRepository>(
//     () => AuthRepositoryImpl(remoteDataSource: sl()),
//   );

//   // Bloc
//   sl.registerFactory(() => AuthBloc(sl()));
// }

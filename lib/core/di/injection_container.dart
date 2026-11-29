import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:renda_na_rota/features/auth/data/repository/auth_repository_impl.dart';
import 'package:renda_na_rota/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:renda_na_rota/features/auth/domain/repository/auth_repository.dart';
import 'package:renda_na_rota/features/dashboard/data/repository/firestore_activity_repository.dart';
import 'package:renda_na_rota/features/dashboard/domain/repository/activity_repository.dart';
import 'package:renda_na_rota/features/dashboard/presentation/bloc/dashboard_bloc.dart';

final getIt = GetIt.instance;

void setupDependencies() {
  getIt
    ..registerLazySingleton<FirebaseAuth>(() => FirebaseAuth.instance)
    ..registerLazySingleton<GoogleSignIn>(() => GoogleSignIn.instance)
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(getIt<FirebaseAuth>(), getIt<GoogleSignIn>()),
    )
    ..registerFactory<AuthBloc>(() => AuthBloc(getIt<AuthRepository>()))
    ..registerLazySingleton<FirebaseFirestore>(() => FirebaseFirestore.instance)
    ..registerLazySingleton<ActivityRepository>(
      () => FirestoreActivityRepository(
        getIt<FirebaseFirestore>(),
        getIt<FirebaseAuth>(),
      ),
    )
    ..registerFactory<DashboardBloc>(
      () => DashboardBloc(getIt<ActivityRepository>()),
    );
}

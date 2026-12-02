import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:renda_na_rota/features/auth/data/repository/auth_repository_impl.dart';
import 'package:renda_na_rota/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:renda_na_rota/features/auth/domain/repository/auth_repository.dart';
import 'package:renda_na_rota/features/activities/data/repository/firestore_activity_repository.dart';
import 'package:renda_na_rota/features/activities/domain/repository/activity_repository.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_bloc.dart';
import 'package:renda_na_rota/features/goals/data/repository/firestore_goal_repository.dart';
import 'package:renda_na_rota/features/goals/domain/goal_repository.dart';
import 'package:renda_na_rota/features/custom_options/data/repository/firestore_custom_option_repository.dart';
import 'package:renda_na_rota/features/custom_options/domain/custom_option_repository.dart';
import 'package:renda_na_rota/features/vehicles/data/repository/firestore_vehicle_repository.dart';
import 'package:renda_na_rota/features/vehicles/domain/vehicle_repository.dart';
import 'package:renda_na_rota/features/recurring_expenses/data/repository/firestore_recurring_expense_repository.dart';
import 'package:renda_na_rota/features/recurring_expenses/domain/recurring_expense_repository.dart';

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
    ..registerFactory<ActivityBloc>(
      () => ActivityBloc(getIt<ActivityRepository>()),
    )
    ..registerLazySingleton<GoalRepository>(
      () => FirestoreGoalRepository(getIt<FirebaseFirestore>(), getIt<FirebaseAuth>()),
    )
    ..registerLazySingleton<CustomOptionRepository>(
      () => FirestoreCustomOptionRepository(getIt<FirebaseFirestore>(), getIt<FirebaseAuth>()),
    )
    ..registerLazySingleton<VehicleRepository>(
      () => FirestoreVehicleRepository(getIt<FirebaseFirestore>(), getIt<FirebaseAuth>()),
    )
    ..registerLazySingleton<RecurringExpenseRepository>(
      () => FirestoreRecurringExpenseRepository(getIt<FirebaseFirestore>(), getIt<FirebaseAuth>()),
    );
}

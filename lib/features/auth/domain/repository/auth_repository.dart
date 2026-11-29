import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/features/auth/domain/entity/user_entity.dart';

abstract interface class AuthRepository {
  Future<Either<Failure, UserEntity>> login(String email, String password);
  Future<Either<Failure, UserEntity>> loginWithGoogle();
  Future<Either<Failure, UserEntity>> signUp(
    String name,
    String email,
    String password,
  );
  Future<Either<Failure, Unit>> forgotPassword(String email);
  Future<Either<Failure, Unit>> signOut();
  Either<Failure, User?> hasUser();
}

import 'package:equatable/equatable.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/features/auth/domain/entity/user_entity.dart';
import 'package:renda_na_rota/features/auth/domain/enum/auth_operation.dart';
import 'package:renda_na_rota/features/auth/domain/enum/auth_status.dart';

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.idle,
    this.operation = AuthOperation.session,
    this.user,
    this.failure,
  });

  final AuthStatus status;
  final AuthOperation operation;
  final UserEntity? user;
  final Failure? failure;

  bool isLoadingFor(AuthOperation target) =>
      status == AuthStatus.loading && operation == target;

  @override
  List<Object?> get props => [status, operation, user, failure];
}

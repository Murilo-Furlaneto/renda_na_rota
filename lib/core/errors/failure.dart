import 'package:equatable/equatable.dart';

sealed class Failure extends Equatable {
  final String message;
  const Failure(this.message);

  @override
  List<Object> get props => [message];
}

final class ServerFailure extends Failure {
  const ServerFailure({String message = 'Erro no servidor.'}) : super(message);
}

final class CacheFailure extends Failure {
  const CacheFailure({String message = 'Erro de cache.'}) : super(message);
}

final class AuthFailure extends Failure {
  const AuthFailure({String message = 'Erro de autenticação.'})
    : super(message);
}

final class AuthCancelledFailure extends Failure {
  const AuthCancelledFailure({String message = 'Autenticação cancelada.'})
    : super(message);
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure({String message = 'Registro não encontrado.'})
    : super(message);
}

final class ValidationFailure extends Failure {
  const ValidationFailure({String message = 'Os dados informados são inválidos.'})
    : super(message);
}

final class UnknownFailure extends Failure {
  const UnknownFailure({String message = 'Ocorreu um erro inesperado.'})
    : super(message);
}

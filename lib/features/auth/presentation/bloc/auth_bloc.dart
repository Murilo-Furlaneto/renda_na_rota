import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/features/auth/presentation/bloc/auth_event.dart';
import 'package:renda_na_rota/features/auth/presentation/bloc/auth_state.dart';
import 'package:renda_na_rota/features/auth/domain/entity/user_entity.dart';
import 'package:renda_na_rota/features/auth/domain/enum/auth_operation.dart';
import 'package:renda_na_rota/features/auth/domain/enum/auth_status.dart';
import 'package:renda_na_rota/features/auth/domain/repository/auth_repository.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repository) : super(_initialState(_repository)) {
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthGoogleLoginRequested>(_onGoogleLoginRequested);
    on<AuthSignUpRequested>(_onSignUpRequested);
    on<AuthGoogleSignUpRequested>(_onGoogleSignUpRequested);
    on<AuthPasswordResetRequested>(_onPasswordResetRequested);
    on<AuthSignOutRequested>(_onSignOutRequested);
  }

  final AuthRepository _repository;

  static AuthState _initialState(AuthRepository repository) {
    final result = repository.hasUser();
    return result.fold(
      (failure) => AuthState(
        status: AuthStatus.failure,
        operation: AuthOperation.session,
        failure: failure,
      ),
      (user) => AuthState(user: _toEntity(user)),
    );
  }

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status == AuthStatus.loading) return;

    emit(
      AuthState(
        status: AuthStatus.loading,
        operation: AuthOperation.login,
        user: state.user,
      ),
    );
    final result = await _repository.login(event.email, event.password);
    result.fold(
      (failure) => emit(
        AuthState(
          status: AuthStatus.failure,
          operation: AuthOperation.login,
          user: state.user,
          failure: failure,
        ),
      ),
      (user) => emit(
        AuthState(
          status: AuthStatus.success,
          operation: AuthOperation.login,
          user: user,
        ),
      ),
    );
  }

  Future<void> _onGoogleLoginRequested(
    AuthGoogleLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _loginWithGoogle(operation: AuthOperation.googleLogin, emit: emit);
  }

  Future<void> _onSignUpRequested(
    AuthSignUpRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status == AuthStatus.loading) return;

    emit(
      AuthState(
        status: AuthStatus.loading,
        operation: AuthOperation.signUp,
        user: state.user,
      ),
    );
    final result = await _repository.signUp(
      event.name,
      event.email,
      event.password,
    );
    result.fold(
      (failure) => emit(
        AuthState(
          status: AuthStatus.failure,
          operation: AuthOperation.signUp,
          user: state.user,
          failure: failure,
        ),
      ),
      (user) => emit(
        AuthState(
          status: AuthStatus.success,
          operation: AuthOperation.signUp,
          user: user,
        ),
      ),
    );
  }

  Future<void> _onGoogleSignUpRequested(
    AuthGoogleSignUpRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _loginWithGoogle(operation: AuthOperation.googleSignUp, emit: emit);
  }

  Future<void> _onPasswordResetRequested(
    AuthPasswordResetRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status == AuthStatus.loading) return;

    emit(
      AuthState(
        status: AuthStatus.loading,
        operation: AuthOperation.passwordReset,
        user: state.user,
      ),
    );
    final result = await _repository.forgotPassword(event.email);
    result.fold(
      (failure) => emit(
        AuthState(
          status: AuthStatus.failure,
          operation: AuthOperation.passwordReset,
          user: state.user,
          failure: failure,
        ),
      ),
      (_) => emit(
        AuthState(
          status: AuthStatus.success,
          operation: AuthOperation.passwordReset,
          user: state.user,
        ),
      ),
    );
  }

  Future<void> _onSignOutRequested(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status == AuthStatus.loading) return;
    emit(
      AuthState(
        status: AuthStatus.loading,
        operation: AuthOperation.signOut,
        user: state.user,
      ),
    );
    final result = await _repository.signOut();
    result.fold(
      (failure) => emit(
        AuthState(
          status: AuthStatus.failure,
          operation: AuthOperation.signOut,
          user: state.user,
          failure: failure,
        ),
      ),
      (_) => emit(
        const AuthState(
          status: AuthStatus.success,
          operation: AuthOperation.signOut,
        ),
      ),
    );
  }

  Future<void> _loginWithGoogle({
    required AuthOperation operation,
    required Emitter<AuthState> emit,
  }) async {
    if (state.status == AuthStatus.loading) return;

    final previousUser = state.user;
    emit(
      AuthState(
        status: AuthStatus.loading,
        operation: operation,
        user: previousUser,
      ),
    );
    final result = await _repository.loginWithGoogle();
    result.fold(
      (failure) {
        if (failure is AuthCancelledFailure) {
          emit(AuthState(user: previousUser));
          return;
        }
        emit(
          AuthState(
            status: AuthStatus.failure,
            operation: operation,
            user: previousUser,
            failure: failure,
          ),
        );
      },
      (user) => emit(
        AuthState(status: AuthStatus.success, operation: operation, user: user),
      ),
    );
  }

  static UserEntity? _toEntity(User? user) {
    if (user == null) return null;
    return UserEntity(name: user.displayName ?? '', email: user.email ?? '');
  }
}

import 'package:firebase_auth/firebase_auth.dart';
import 'package:renda_na_rota/core/di/repository_providers.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_provider.g.dart';

@riverpod
class Auth extends _$Auth {
  @override
  FutureOr<User?> build() {
    final repository = ref.watch(authRepositoryProvider);
    final result = repository.hasUser();

    return result.fold((failure) => throw failure, (user) => user);
  }

  Future<void> login(String email, String password) async {
    state = const AsyncLoading();
    final repository = ref.read(authRepositoryProvider);
    final result = await repository.login(email, password);

    if (!ref.mounted) return;

    state = result.fold((failure) => AsyncError(failure, StackTrace.current), (
      _,
    ) {
      return repository.hasUser().fold(
        (failure) => AsyncError(failure, StackTrace.current),
        (user) => AsyncData(user),
      );
    });
  }

  Future<void> loginWithGoogle() async {
    final previousState = state;
    state = const AsyncLoading();
    final repository = ref.read(authRepositoryProvider);
    final result = await repository.loginWithGoogle();

    if (!ref.mounted) return;

    state = result.fold(
      (failure) {
        if (failure is AuthCancelledFailure) {
          return previousState;
        }
        return AsyncError(failure, StackTrace.current);
      },
      (_) {
        return repository.hasUser().fold(
          (failure) => AsyncError(failure, StackTrace.current),
          (user) => AsyncData(user),
        );
      },
    );
  }

  Future<bool> signUp(String name, String email, String password) async {
    state = const AsyncLoading();
    final repository = ref.read(authRepositoryProvider);
    final result = await repository.signUp(name, email, password);

    if (!ref.mounted) return false;

    final nextState = result.fold<AsyncValue<User?>>(
      (failure) => AsyncError<User?>(failure, StackTrace.current),
      (_) {
        return repository.hasUser().fold<AsyncValue<User?>>(
          (failure) => AsyncError<User?>(failure, StackTrace.current),
          (user) => AsyncData<User?>(user),
        );
      },
    );
    state = nextState;
    return result.isRight() && !nextState.hasError;
  }

  Future<bool> forgotPassword(String email) async {
    final previousState = state;
    state = const AsyncLoading();
    final repository = ref.read(authRepositoryProvider);
    final result = await repository.forgotPassword(email);

    if (!ref.mounted) return false;

    state = result.fold(
      (failure) => AsyncError(failure, StackTrace.current),
      (_) => previousState,
    );
    return result.isRight();
  }
}

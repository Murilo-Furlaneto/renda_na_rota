import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/core/errors/firebase_auth_exception_extension.dart';
import 'package:renda_na_rota/core/log/app_logger.dart';
import 'package:renda_na_rota/features/auth/data/model/user_credential_model.dart';
import 'package:renda_na_rota/features/auth/domain/entity/user_entity.dart';
import 'package:renda_na_rota/features/auth/domain/repository/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._firebaseAuth, this._googleSignIn);

  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;
  Future<void>? _googleSignInInitialization;
  static const String _className = 'AuthRepositoryImpl';
  static const String _unexpectedErrorMessage =
      'Ocorreu um erro inesperado. Tente novamente.';

  @override
  Future<Either<Failure, Unit>> forgotPassword(String email) async {
    try {
      AppLogger.info('$_className: Enviando um email para redefinir senha.');
      await _firebaseAuth.sendPasswordResetEmail(email: email);
      AppLogger.debug('$_className: Email de redefinição enviado.');
      return right(unit);
    } on FirebaseAuthException catch (e, stackTrace) {
      AppLogger.error(
        '$_className: Erro ao redefinir senha [${e.code}]: ${e.message}',
        e,
        stackTrace,
      );
      return left(AuthFailure(message: e.passwordResetUserMessage));
    } catch (e, stackTrace) {
      AppLogger.error('$_className: Erro ao redefinir senha.', e, stackTrace);
      return left(const AuthFailure(message: _unexpectedErrorMessage));
    }
  }

  @override
  Future<Either<Failure, Unit>> signOut() async {
    AppLogger.info('$_className: Encerrando sessão.');
    try {
      await _firebaseAuth.signOut();
      AppLogger.debug('$_className: Sessão encerrada.');
      return right(unit);
    } on FirebaseAuthException catch (e, stackTrace) {
      AppLogger.error(
        '$_className: Erro ao sair da conta [${e.code}]: ${e.message}',
        e,
        stackTrace,
      );
      return left(AuthFailure(message: e.userMessage));
    } catch (e, stackTrace) {
      AppLogger.error('$_className: Erro ao sair da conta.', e, stackTrace);
      return left(const AuthFailure(message: _unexpectedErrorMessage));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> login(
    String email,
    String password,
  ) async {
    try {
      AppLogger.info('$_className: Iniciando o login.');
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final model = UserCredentialModel.fromUserFirebase(credential);
      AppLogger.debug('$_className: Login concluído com sucesso.');
      return right(model);
    } on FirebaseAuthException catch (e, stackTrace) {
      AppLogger.error(
        '$_className: Erro ao fazer o login [${e.code}]: ${e.message}',
        e,
        stackTrace,
      );
      return left(AuthFailure(message: e.userMessage));
    } catch (e, stackTrace) {
      AppLogger.error('$_className: Erro ao fazer o login.', e, stackTrace);
      return left(const AuthFailure(message: _unexpectedErrorMessage));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> loginWithGoogle() async {
    try {
      if (!_googleSignIn.supportsAuthenticate()) {
        AppLogger.warning(
          '$_className: Login com Google indisponível nesta plataforma.',
        );
        return left(
          const AuthFailure(
            message: 'Login com Google não está disponível nesta plataforma.',
          ),
        );
      }

      await (_googleSignInInitialization ??= _googleSignIn.initialize());
      final googleUser = await _googleSignIn.authenticate();
      final idToken = googleUser.authentication.idToken;
      if (idToken == null) {
        AppLogger.error('$_className: Google não retornou um token de ID.');
        return left(
          const AuthFailure(
            message: 'Não foi possível obter o token da conta Google.',
          ),
        );
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCredential = await _firebaseAuth.signInWithCredential(
        credential,
      );
      final model = UserCredentialModel.fromUserFirebase(userCredential);
      AppLogger.debug('$_className: Login com Google concluído com sucesso.');
      return right(model);
    } on FirebaseAuthException catch (e, stackTrace) {
      AppLogger.error(
        '$_className: Erro no login com Google [${e.code}]: ${e.message}',
        e,
        stackTrace,
      );
      return left(AuthFailure(message: e.userMessage));
    } on GoogleSignInException catch (e, stackTrace) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        AppLogger.info('$_className: Login com Google cancelado pelo usuário.');
        return left(const AuthCancelledFailure());
      }

      final message = e.description ?? 'Não foi possível entrar com Google.';
      AppLogger.error(
        '$_className: Erro no login com Google: $message',
        e,
        stackTrace,
      );
      return left(AuthFailure(message: message));
    } catch (e, stackTrace) {
      AppLogger.error('$_className: Erro no login com Google.', e, stackTrace);
      return left(const AuthFailure(message: _unexpectedErrorMessage));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> signUp(
    String name,
    String email,
    String password,
  ) async {
    try {
      AppLogger.info('$_className: Criando usuário.');
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        AppLogger.error('$_className: Firebase não retornou o usuário criado.');
        return left(
          const AuthFailure(message: 'Firebase não retornou o usuário criado.'),
        );
      }

      final displayName = name.trim();
      await user.updateDisplayName(displayName);
      final model = UserCredentialModel(
        name: displayName,
        email: user.email ?? email,
      );
      AppLogger.debug('$_className: Conta criada com sucesso.');
      return right(model);
    } on FirebaseAuthException catch (e, stackTrace) {
      AppLogger.error(
        '$_className: Erro ao criar usuário [${e.code}]: ${e.message}',
        e,
        stackTrace,
      );
      return left(AuthFailure(message: e.userMessage));
    } catch (e, stackTrace) {
      AppLogger.error('$_className: Erro ao criar usuário.', e, stackTrace);
      return left(const AuthFailure(message: _unexpectedErrorMessage));
    }
  }

  @override
  Either<Failure, UserEntity?> hasUser() {
    try {
      AppLogger.info('$_className: Verificando usuário autenticado.');
      final user = _firebaseAuth.currentUser;
      AppLogger.debug(
        user == null
            ? '$_className: Nenhuma sessão ativa.'
            : '$_className: Sessão ativa encontrada.',
      );
      return right(
        user == null ? null : UserCredentialModel.fromFirebaseUser(user),
      );
    } on FirebaseAuthException catch (e, stackTrace) {
      AppLogger.error(
        '$_className: Erro ao verificar usuário [${e.code}]: ${e.message}',
        e,
        stackTrace,
      );
      return left(AuthFailure(message: e.userMessage));
    } catch (e, stackTrace) {
      AppLogger.error('$_className: Erro ao verificar usuário.', e, stackTrace);
      return left(const AuthFailure(message: _unexpectedErrorMessage));
    }
  }
}

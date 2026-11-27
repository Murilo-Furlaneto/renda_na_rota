import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:renda_na_rota/core/di/injection_container.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/core/errors/firebase_auth_exception_extension.dart';
import 'package:renda_na_rota/core/routes/app_routes.dart';
import 'package:renda_na_rota/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:renda_na_rota/features/domain/entity/user_entity.dart';
import 'package:renda_na_rota/features/domain/repository/auth_repository.dart';
import 'package:renda_na_rota/main.dart';

void main() {
  tearDown(() async {
    await getIt.reset();
  });

  test('mapeia erros comuns do Firebase para mensagens em português', () {
    expect(
      FirebaseAuthException(
        code: 'invalid-credential',
        message: 'technical message',
      ).userMessage,
      'E-mail ou senha incorretos.',
    );
    expect(
      FirebaseAuthException(code: 'weak-password').userMessage,
      'A senha não atende à política de segurança.',
    );
    expect(
      FirebaseAuthException(code: 'user-not-found').passwordResetUserMessage,
      'Não foi possível enviar as instruções. Verifique o e-mail e tente novamente.',
    );
  });

  testWidgets('navega entre as telas de login, cadastro e recuperação', (
    tester,
  ) async {
    await _pumpLoginApp(tester, _FakeAuthRepository());

    expect(find.text('Entrar na conta'), findsOneWidget);

    await tester.tap(find.text('Esqueceu a senha?'));
    await tester.pumpAndSettle();
    expect(find.text('Recuperar Senha'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(Icons.arrow_back_rounded),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Entrar na conta'), findsOneWidget);

    await tester.ensureVisible(find.text('Cadastre-se'));
    await tester.tap(find.text('Cadastre-se'));
    await tester.pumpAndSettle();
    expect(find.text('Criar conta'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(Icons.arrow_back_rounded),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Entrar na conta'), findsOneWidget);
  });

  testWidgets('login valida, normaliza o e-mail e mostra sucesso', (
    tester,
  ) async {
    final repository = _FakeAuthRepository();
    await _pumpLoginApp(tester, repository);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      '  motorista@example.com  ',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'senha123');
    await tester.ensureVisible(find.text('Entrar'));
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(repository.loginCalls, 1);
    expect(repository.lastEmail, 'motorista@example.com');
    expect(repository.lastPassword, 'senha123');
    expect(find.text('Bem-vindo(a), Motorista!'), findsOneWidget);
  });

  testWidgets('login rejeita e-mail inválido e exibe falha do repositório', (
    tester,
  ) async {
    final repository = _FakeAuthRepository()
      ..loginFailure = const AuthFailure(message: 'Credenciais inválidas.');
    await _pumpLoginApp(tester, repository);

    await tester.enterText(find.byType(TextFormField).at(0), 'ana@..com');
    await tester.enterText(find.byType(TextFormField).at(1), 'senha123');
    await tester.ensureVisible(find.text('Entrar'));
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('E-mail inválido'), findsOneWidget);
    expect(repository.loginCalls, 0);

    await tester.enterText(find.byType(TextFormField).at(0), 'ana@example.com');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(repository.loginCalls, 1);
    expect(find.text('Credenciais inválidas.'), findsOneWidget);
  });

  testWidgets('exibe falha ao consultar a sessão inicial', (tester) async {
    final repository = _FakeAuthRepository()
      ..sessionFailure = const AuthFailure(
        message: 'Não foi possível verificar a sessão.',
      );
    await _pumpLoginApp(tester, repository);

    expect(find.text('Não foi possível verificar a sessão.'), findsOneWidget);
  });

  testWidgets(
    'login mantém estado de carregamento e impede envios duplicados',
    (tester) async {
      final repository = _FakeAuthRepository()..loginGate = Completer<void>();
      await _pumpLoginApp(tester, repository);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'ana@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'senha123');
      await tester.ensureVisible(find.text('Entrar'));
      await tester.tap(find.text('Entrar'));
      await tester.pump();

      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      final googleButton = tester.widget<OutlinedButton>(
        find.byType(OutlinedButton),
      );
      expect(button.onPressed, isNull);
      expect(googleButton.onPressed, isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(repository.loginCalls, 1);

      repository.loginGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Bem-vindo(a), Motorista!'), findsOneWidget);
    },
  );

  testWidgets('login Google mostra sucesso, falha e ignora cancelamento', (
    tester,
  ) async {
    final repository = _FakeAuthRepository()
      ..googleLoginFailure = const AuthCancelledFailure();
    await _pumpLoginApp(tester, repository);

    await tester.ensureVisible(find.text('Continuar com o Google'));
    await tester.tap(find.text('Continuar com o Google'));
    await tester.pumpAndSettle();
    expect(find.text('Autenticação cancelada.'), findsNothing);
    expect(repository.googleLoginCalls, 1);

    repository.googleLoginFailure = const AuthFailure(
      message: 'Falha ao entrar com Google.',
    );
    await tester.tap(find.text('Continuar com o Google'));
    await tester.pumpAndSettle();
    expect(find.text('Falha ao entrar com Google.'), findsOneWidget);

    repository.googleLoginFailure = null;
    await tester.tap(find.text('Continuar com o Google'));
    await tester.pumpAndSettle();
    expect(find.text('Bem-vindo(a), Motorista!'), findsOneWidget);
    expect(repository.googleLoginCalls, 3);
  });

  testWidgets('cadastro exige aceite dos termos antes de ambos os métodos', (
    tester,
  ) async {
    final repository = _FakeAuthRepository();
    await _pumpLoginApp(tester, repository);
    await _openSignUp(tester);

    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    await tester.ensureVisible(find.text('Criar Conta Gratuita'));
    await tester.tap(find.text('Criar Conta Gratuita'));
    await tester.pumpAndSettle();
    expect(
      find.text('Por favor, aceite os termos para continuar.'),
      findsOneWidget,
    );
    expect(repository.signUpCalls, 0);

    await tester.ensureVisible(find.text('Cadastrar com o Google'));
    await tester.tap(find.text('Cadastrar com o Google'));
    await tester.pumpAndSettle();
    expect(repository.googleLoginCalls, 0);

    await _acceptTerms(tester);
    await tester.ensureVisible(find.text('Cadastrar com o Google'));
    repository.googleLoginFailure = const AuthFailure(
      message: 'Falha ao criar conta Google.',
    );
    await tester.tap(find.text('Cadastrar com o Google'));
    await tester.pumpAndSettle();
    expect(find.text('Falha ao criar conta Google.'), findsOneWidget);

    repository.googleLoginFailure = null;
    await tester.tap(find.text('Cadastrar com o Google'));
    await tester.pumpAndSettle();
    expect(repository.googleLoginCalls, 2);
    expect(find.text('Conta Google conectada com sucesso.'), findsOneWidget);
  });

  testWidgets('cadastro valida os campos e mostra erro do Firebase', (
    tester,
  ) async {
    final repository = _FakeAuthRepository()
      ..signUpFailure = const AuthFailure(
        message: 'Este e-mail já está cadastrado.',
      );
    await _pumpLoginApp(tester, repository);
    await _openSignUp(tester);
    await _acceptTerms(tester);

    await tester.enterText(find.byType(TextFormField).at(1), 'ana@..com');
    await tester.enterText(find.byType(TextFormField).at(2), 'ABC@123');
    await tester.ensureVisible(find.text('Criar Conta Gratuita'));
    await tester.tap(find.text('Criar Conta Gratuita'));
    await tester.pumpAndSettle();
    expect(find.text('Informe seu nome'), findsOneWidget);
    expect(find.text('E-mail inválido'), findsOneWidget);
    expect(repository.signUpCalls, 0);

    await tester.enterText(find.byType(TextFormField).at(0), 'Ana Motorista');
    await tester.enterText(find.byType(TextFormField).at(1), 'ana@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'senha123');
    await tester.tap(find.text('Criar Conta Gratuita'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'A senha precisa ter uma letra maiúscula, um caractere especial.',
      ),
      findsOneWidget,
    );
    expect(repository.signUpCalls, 0);

    await tester.enterText(find.byType(TextFormField).at(2), 'ABC@123');
    await tester.tap(find.text('Criar Conta Gratuita'));
    await tester.pumpAndSettle();
    expect(repository.signUpCalls, 1);
    expect(find.text('Este e-mail já está cadastrado.'), findsOneWidget);
  });

  testWidgets('cadastro envia dados normalizados e confirma sucesso', (
    tester,
  ) async {
    final repository = _FakeAuthRepository();
    await _pumpLoginApp(tester, repository);
    await _openSignUp(tester);
    await _acceptTerms(tester);

    await tester.enterText(find.byType(TextFormField).at(0), ' Ana Motorista ');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      ' ana@example.com ',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'ABC@123');
    await tester.ensureVisible(find.text('Criar Conta Gratuita'));
    await tester.tap(find.text('Criar Conta Gratuita'));
    await tester.pumpAndSettle();

    expect(repository.signUpCalls, 1);
    expect(repository.lastName, 'Ana Motorista');
    expect(repository.lastEmail, 'ana@example.com');
    expect(repository.lastPassword, 'ABC@123');
    expect(find.text('Conta criada com sucesso.'), findsOneWidget);
  });

  testWidgets('recuperação valida e-mail e exibe falha do repositório', (
    tester,
  ) async {
    final repository = _FakeAuthRepository()
      ..forgotPasswordFailure = const AuthFailure(
        message: 'Não foi possível enviar o e-mail.',
      );
    await _pumpLoginApp(tester, repository);
    await _openForgotPassword(tester);

    await tester.enterText(find.byType(TextFormField), 'ana@..com');
    await tester.tap(find.text('Enviar instruções por e-mail'));
    await tester.pumpAndSettle();
    expect(find.text('E-mail inválido'), findsOneWidget);
    expect(repository.forgotPasswordCalls, 0);

    await tester.enterText(find.byType(TextFormField), 'ana@example.com');
    await tester.tap(find.text('Enviar instruções por e-mail'));
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível enviar o e-mail.'), findsOneWidget);
    expect(find.text('E-mail enviado!'), findsNothing);
  });

  testWidgets('recuperação envia e-mail, permite reenvio e volta ao login', (
    tester,
  ) async {
    final repository = _FakeAuthRepository();
    await _pumpLoginApp(tester, repository);
    await _openForgotPassword(tester);

    await tester.enterText(find.byType(TextFormField), '  ana@example.com  ');
    await tester.tap(find.text('Enviar instruções por e-mail'));
    await tester.pumpAndSettle();
    expect(repository.forgotPasswordCalls, 1);
    expect(repository.lastResetEmail, 'ana@example.com');
    expect(find.text('E-mail enviado!'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().contains('ana@example.com'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Reenviar para outro e-mail'));
    await tester.pumpAndSettle();
    expect(find.text('Enviar instruções por e-mail'), findsOneWidget);

    await tester.tap(find.text('Enviar instruções por e-mail'));
    await tester.pumpAndSettle();
    expect(repository.forgotPasswordCalls, 2);

    await tester.tap(find.text('Voltar para o Login'));
    await tester.pumpAndSettle();
    expect(find.text('Entrar na conta'), findsOneWidget);
  });

  testWidgets('erro de login não vaza para o fluxo de recuperação', (
    tester,
  ) async {
    final repository = _FakeAuthRepository()
      ..loginFailure = const AuthFailure(
        message: 'E-mail ou senha incorretos.',
      );
    await _pumpLoginApp(tester, repository);

    await tester.enterText(find.byType(TextFormField).at(0), 'ana@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'senha-errada');
    await tester.ensureVisible(find.text('Entrar'));
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);

    await tester.tap(find.text('Esqueceu a senha?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'ana@example.com');
    await tester.tap(find.text('Enviar instruções por e-mail'));
    await tester.pumpAndSettle();

    expect(find.text('E-mail enviado!'), findsOneWidget);
    expect(find.text('E-mail ou senha incorretos.'), findsNothing);
  });
}

Future<void> _pumpLoginApp(
  WidgetTester tester,
  _FakeAuthRepository repository,
) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await getIt.reset();
  getIt.registerSingleton<AuthRepository>(repository);
  getIt.registerFactory<AuthBloc>(() => AuthBloc(getIt<AuthRepository>()));
  AppRoutes.router.go(AppRoutes.login);
  await tester.pumpWidget(const RendaNaRotaApp());
  await tester.pumpAndSettle();
}

Future<void> _openSignUp(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Cadastre-se'));
  await tester.tap(find.text('Cadastre-se'));
  await tester.pumpAndSettle();
}

Future<void> _openForgotPassword(WidgetTester tester) async {
  await tester.tap(find.text('Esqueceu a senha?'));
  await tester.pumpAndSettle();
}

Future<void> _acceptTerms(WidgetTester tester) async {
  await tester.ensureVisible(find.byType(Checkbox));
  if (!tester.widget<Checkbox>(find.byType(Checkbox)).value!) {
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
  }
}

class _FakeAuthRepository implements AuthRepository {
  int loginCalls = 0;
  int googleLoginCalls = 0;
  int signUpCalls = 0;
  int forgotPasswordCalls = 0;
  String? lastName;
  String? lastEmail;
  String? lastPassword;
  String? lastResetEmail;
  Failure? googleLoginFailure;
  Failure? loginFailure;
  Failure? sessionFailure;
  Failure? signUpFailure;
  Failure? forgotPasswordFailure;
  Completer<void>? loginGate;

  @override
  Future<Either<Failure, UserEntity>> login(
    String email,
    String password,
  ) async {
    loginCalls++;
    lastEmail = email;
    lastPassword = password;
    await loginGate?.future;
    final failure = loginFailure;
    if (failure != null) {
      return left(failure);
    }
    return right(UserEntity(name: 'Motorista', email: email));
  }

  @override
  Future<Either<Failure, UserEntity>> signUp(
    String name,
    String email,
    String password,
  ) async {
    signUpCalls++;
    lastName = name;
    lastEmail = email;
    lastPassword = password;
    final failure = signUpFailure;
    if (failure != null) {
      return left(failure);
    }
    return right(UserEntity(name: 'Motorista', email: email));
  }

  @override
  Future<Either<Failure, UserEntity>> loginWithGoogle() async {
    googleLoginCalls++;
    final failure = googleLoginFailure;
    if (failure != null) {
      return left(failure);
    }
    return right(
      const UserEntity(name: 'Motorista', email: 'google@example.com'),
    );
  }

  @override
  Future<Either<Failure, Unit>> forgotPassword(String email) async {
    forgotPasswordCalls++;
    lastResetEmail = email;
    final failure = forgotPasswordFailure;
    if (failure != null) {
      return left(failure);
    }
    return right(unit);
  }

  @override
  Either<Failure, User?> hasUser() {
    final failure = sessionFailure;
    if (failure != null) {
      return left(failure);
    }
    return right(null);
  }
}

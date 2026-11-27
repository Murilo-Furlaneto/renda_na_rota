import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:renda_na_rota/core/di/repository_providers.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/core/errors/firebase_auth_exception_extension.dart';
import 'package:renda_na_rota/core/routes/app_routes.dart';
import 'package:renda_na_rota/features/domain/entity/user_entity.dart';
import 'package:renda_na_rota/features/domain/repository/auth_repository.dart';
import 'package:renda_na_rota/main.dart';

void main() {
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

  testWidgets('envia as credenciais de login ao auth provider', (tester) async {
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
  });

  testWidgets('rejeita e-mail malformado antes de chamar o provider', (
    tester,
  ) async {
    final repository = _FakeAuthRepository();

    await _pumpLoginApp(tester, repository);
    await tester.enterText(find.byType(TextFormField).at(0), 'ana@..com');
    await tester.enterText(find.byType(TextFormField).at(1), 'senha123');
    await tester.ensureVisible(find.text('Entrar'));
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('E-mail inválido'), findsOneWidget);
    expect(repository.loginCalls, 0);
  });

  testWidgets('chama o login Google pelo auth provider', (tester) async {
    final repository = _FakeAuthRepository();

    await _pumpLoginApp(tester, repository);

    await tester.ensureVisible(find.text('Continuar com o Google'));
    await tester.tap(find.text('Continuar com o Google'));
    await tester.pumpAndSettle();

    expect(repository.googleLoginCalls, 1);
  });

  testWidgets('não mostra erro quando o login Google é cancelado', (
    tester,
  ) async {
    final repository = _FakeAuthRepository()
      ..googleLoginFailure = const AuthCancelledFailure();

    await _pumpLoginApp(tester, repository);
    await tester.ensureVisible(find.text('Continuar com o Google'));
    await tester.tap(find.text('Continuar com o Google'));
    await tester.pumpAndSettle();

    expect(find.text('Autenticação cancelada.'), findsNothing);
  });

  testWidgets('envia os dados de cadastro ao auth provider', (tester) async {
    final repository = _FakeAuthRepository();

    await _pumpLoginApp(tester, repository);
    await tester.ensureVisible(find.text('Cadastre-se'));
    await tester.tap(find.text('Cadastre-se'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Ana Motorista');
    await tester.enterText(find.byType(TextFormField).at(1), 'ana@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'ABC@123');
    await tester.ensureVisible(find.text('Criar Conta Gratuita'));
    await tester.tap(find.text('Criar Conta Gratuita'));
    await tester.pumpAndSettle();

    expect(repository.signUpCalls, 1);
    expect(repository.lastName, 'Ana Motorista');
    expect(repository.lastEmail, 'ana@example.com');
    expect(repository.lastPassword, 'ABC@123');
  });

  testWidgets('cadastro com sucesso substitui o erro anterior do login', (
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

    final signUpButton = tester.widget<TextButton>(
      find.ancestor(
        of: find.text('Cadastre-se'),
        matching: find.byType(TextButton),
      ),
    );
    signUpButton.onPressed!.call();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Ana Motorista');
    await tester.enterText(find.byType(TextFormField).at(1), 'ana@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'ABC@123');
    await tester.ensureVisible(find.text('Criar Conta Gratuita'));
    await tester.tap(find.text('Criar Conta Gratuita'));
    await tester.pumpAndSettle();

    expect(find.text('Conta criada com sucesso.'), findsOneWidget);
    expect(find.text('E-mail ou senha incorretos.'), findsNothing);
  });

  testWidgets('exige os requisitos de senha antes de criar a conta', (
    tester,
  ) async {
    final repository = _FakeAuthRepository();

    await _pumpLoginApp(tester, repository);
    await tester.ensureVisible(find.text('Cadastre-se'));
    await tester.tap(find.text('Cadastre-se'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Ana Motorista');
    await tester.enterText(find.byType(TextFormField).at(1), 'ana@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'senha123');
    await tester.ensureVisible(find.text('Criar Conta Gratuita'));
    await tester.tap(find.text('Criar Conta Gratuita'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'A senha precisa ter uma letra maiúscula, um caractere especial.',
      ),
      findsOneWidget,
    );
    expect(repository.signUpCalls, 0);
  });

  testWidgets('envia e-mail de recuperação pelo auth provider', (tester) async {
    final repository = _FakeAuthRepository();

    await _pumpLoginApp(tester, repository);
    await tester.tap(find.text('Esqueceu a senha?'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '  ana@example.com  ');
    await tester.tap(find.text('Enviar instruções por e-mail'));
    await tester.pumpAndSettle();

    expect(repository.forgotPasswordCalls, 1);
    expect(repository.lastResetEmail, 'ana@example.com');
    expect(find.text('E-mail enviado!'), findsOneWidget);
  });

  testWidgets('usa o login Google no botão de cadastro', (tester) async {
    final repository = _FakeAuthRepository();

    await _pumpLoginApp(tester, repository);
    await tester.ensureVisible(find.text('Cadastre-se'));
    await tester.tap(find.text('Cadastre-se'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Cadastrar com o Google'));
    await tester.tap(find.text('Cadastrar com o Google'));
    await tester.pumpAndSettle();

    expect(repository.googleLoginCalls, 1);
  });
}

Future<void> _pumpLoginApp(
  WidgetTester tester,
  _FakeAuthRepository repository,
) async {
  AppRoutes.router.go(AppRoutes.login);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
      child: const RendaNaRotaApp(),
    ),
  );
  await tester.pumpAndSettle();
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

  @override
  Future<Either<Failure, UserEntity>> login(
    String email,
    String password,
  ) async {
    loginCalls++;
    lastEmail = email;
    lastPassword = password;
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
    return right(unit);
  }

  @override
  Either<Failure, User?> hasUser() => right(null);
}

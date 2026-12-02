import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:renda_na_rota/core/di/injection_container.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/core/errors/firebase_auth_exception_extension.dart';
import 'package:renda_na_rota/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:renda_na_rota/features/auth/domain/entity/user_entity.dart';
import 'package:renda_na_rota/features/auth/domain/repository/auth_repository.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/activities/domain/repository/activity_repository.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_bloc.dart';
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
    expect(find.text('Painel principal'), findsOneWidget);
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

  testWidgets('restaura sessão existente diretamente no dashboard', (
    tester,
  ) async {
    final repository = _FakeAuthRepository()
      ..sessionUser = const UserEntity(
        name: 'Motorista',
        email: 'driver@example.com',
      );
    await _pumpLoginApp(tester, repository);

    expect(find.text('Painel principal'), findsOneWidget);
    expect(find.text('Olá, Motorista! 👋'), findsOneWidget);
    expect(find.text('Entrar na conta'), findsNothing);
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
      expect(find.text('Olá, Motorista! 👋'), findsOneWidget);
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
    expect(find.text('Painel principal'), findsOneWidget);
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
    expect(find.text('Painel principal'), findsOneWidget);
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
    expect(find.text('Painel principal'), findsOneWidget);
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

  testWidgets(
    'dashboard registra lançamentos e atualiza histórico e detalhes',
    (tester) async {
      final authRepository = _FakeAuthRepository();
      final activityRepository = _FakeActivityRepository();
      await _pumpLoginApp(
        tester,
        authRepository,
        activityRepository: activityRepository,
      );
      await _login(tester);
      expect(find.text('Painel principal'), findsOneWidget);

      await tester.tap(find.byTooltip('Adicionar lançamento'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('activity-amount')),
        '48,00',
      );
      await tester.enterText(
        find.byKey(const ValueKey('activity-distance')),
        '8,4',
      );
      await tester.enterText(
        find.byKey(const ValueKey('activity-duration')),
        '18',
      );
      expect(find.textContaining('Combustível estimado'), findsOneWidget);
      expect(find.text('R\$ 43,80'), findsOneWidget);
      await tester.tap(find.text('Salvar Corrida'));
      await tester.pumpAndSettle();

      expect(activityRepository.activities, hasLength(1));
      expect(activityRepository.activities.single.fuelCostCents, 420);
      expect(activityRepository.activities.single.fuelCostPerKmCents, 50);
      expect(activityRepository.activities.single.netCents, 4380);
      expect(find.text('R\$ 43,80'), findsOneWidget);

      await tester.tap(find.text('Histórico'));
      await tester.pumpAndSettle();
      expect(find.text('Minhas corridas e gastos'), findsOneWidget);
      expect(find.text('Corrida Uber'), findsOneWidget);
      await tester.tap(find.text('Corrida Uber'));
      await tester.pumpAndSettle();
      expect(find.text('Detalhes da corrida'), findsOneWidget);
      expect(find.text('R\$ 43,80'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Editar lançamento'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Editar lançamento'));
      await tester.pumpAndSettle();
      expect(find.text('Editar Lançamento'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('activity-fuel-rate')),
        '0,65',
      );
      await tester.ensureVisible(find.text('Salvar alterações'));
      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();
      expect(find.text('Detalhes da corrida'), findsOneWidget);
      expect(activityRepository.activities.single.fuelCostPerKmCents, 65);
      expect(activityRepository.activities.single.fuelCostCents, 546);
      expect(activityRepository.activities.single.netCents, 4254);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Corrida Uber'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir lançamento'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir').last);
      await tester.pumpAndSettle();
      expect(activityRepository.activities, isEmpty);
      expect(find.text('Nenhum lançamento para este filtro.'), findsOneWidget);
    },
  );

  testWidgets('form registra despesa sem estimar combustível', (tester) async {
    final activityRepository = _FakeActivityRepository();
    await _pumpLoginApp(
      tester,
      _FakeAuthRepository(),
      activityRepository: activityRepository,
    );
    await _login(tester);
    await tester.tap(find.byTooltip('Adicionar lançamento'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Despesa'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Manutenção'));
    await tester.enterText(
      find.byKey(const ValueKey('activity-amount')),
      '120,00',
    );
    expect(find.text('Distância (km)'), findsNothing);
    expect(find.textContaining('LUCRO LÍQUIDO ESTIMADO'), findsNothing);

    await tester.tap(find.text('Salvar Despesa'));
    await tester.pumpAndSettle();

    final expense = activityRepository.activities.single;
    expect(expense.kind, ActivityKind.expense);
    expect(expense.category, 'Manutenção');
    expect(expense.title, 'Despesa Manutenção');
    expect(expense.amountCents, 12000);
    expect(expense.fuelCostCents, 0);
    expect(expense.netCents, -12000);
  });

  testWidgets('calcula e persiste taxa percentual da plataforma', (
    tester,
  ) async {
    final activityRepository = _FakeActivityRepository();
    await _pumpLoginApp(
      tester,
      _FakeAuthRepository(),
      activityRepository: activityRepository,
    );
    await _login(tester);
    await tester.tap(find.byTooltip('Adicionar lançamento'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('activity-amount')),
      '85,00',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('activity-fee-preset-20')),
    );
    await tester.tap(find.byKey(const ValueKey('activity-fee-preset-20')));
    await tester.enterText(
      find.byKey(const ValueKey('activity-distance')),
      '10',
    );
    await tester.scrollUntilVisible(
      find.text('R\$ 63,00'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('R\$ 63,00'), findsOneWidget);

    await tester.tap(find.text('Salvar Corrida'));
    await tester.pumpAndSettle();

    final trip = activityRepository.activities.single;
    expect(trip.amountCents, 8500);
    expect(trip.platformFeeCents, 1700);
    expect(trip.fuelCostCents, 500);
    expect(trip.netCents, 6300);
  });

  testWidgets('impede salvar taxa maior que o valor bruto', (tester) async {
    final activityRepository = _FakeActivityRepository();
    await _pumpLoginApp(
      tester,
      _FakeAuthRepository(),
      activityRepository: activityRepository,
    );
    await _login(tester);
    await tester.tap(find.byTooltip('Adicionar lançamento'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('activity-amount')),
      '85,00',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('activity-platform-fee')),
    );
    await tester.enterText(
      find.byKey(const ValueKey('activity-platform-fee')),
      '86,00',
    );
    await tester.tap(find.text('Salvar Corrida'));
    await tester.pumpAndSettle();

    expect(find.text('A taxa não pode superar o valor bruto.'), findsOneWidget);
    expect(activityRepository.activities, isEmpty);
  });

  testWidgets(
    'exibe falha de leitura retornada pelo repositório de atividades',
    (tester) async {
      final repository = _FakeActivityRepository()
        ..watchFailure = const ServerFailure(
          message: 'Falha ao carregar lançamentos.',
        );
      await _pumpLoginApp(
        tester,
        _FakeAuthRepository(),
        activityRepository: repository,
      );
      await _login(tester);

      expect(find.text('Falha ao carregar lançamentos.'), findsOneWidget);
    },
  );

  testWidgets('exibe falha de gravação retornada pelo repositório', (
    tester,
  ) async {
    final repository = _FakeActivityRepository()
      ..saveFailure = const ServerFailure(message: 'Falha ao salvar corrida.');
    await _pumpLoginApp(
      tester,
      _FakeAuthRepository(),
      activityRepository: repository,
    );
    await _login(tester);
    await tester.tap(find.byTooltip('Adicionar lançamento'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('activity-amount')),
      '20,00',
    );
    await tester.tap(find.text('Salvar Corrida'));
    await tester.pumpAndSettle();

    expect(find.text('Falha ao salvar corrida.'), findsOneWidget);
    expect(find.text('Novo Lançamento'), findsOneWidget);
    expect(repository.activities, isEmpty);
  });

  testWidgets('perfil usa dados autenticados e confirma logout', (
    tester,
  ) async {
    final repository = _FakeAuthRepository();
    await _pumpLoginApp(tester, repository);
    await _login(tester);
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Motorista'), findsOneWidget);
    expect(find.text('driver@example.com'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Sair da conta'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Sair da conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sair').last);
    await tester.pumpAndSettle();
    expect(repository.signOutCalls, 1);
    expect(find.text('Entrar na conta'), findsOneWidget);
  });
}

Future<void> _pumpLoginApp(
  WidgetTester tester,
  _FakeAuthRepository repository, {
  _FakeActivityRepository? activityRepository,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await getIt.reset();
  getIt.registerSingleton<AuthRepository>(repository);
  getIt.registerFactory<AuthBloc>(() => AuthBloc(getIt<AuthRepository>()));
  final activities = activityRepository ?? _FakeActivityRepository();
  getIt.registerSingleton<ActivityRepository>(
    activities,
    dispose: (_) => activities.close(),
  );
  getIt.registerFactory<ActivityBloc>(
    () => ActivityBloc(getIt<ActivityRepository>()),
  );
  await tester.pumpWidget(const RendaNaRotaApp());
  await tester.pumpAndSettle();
}

Future<void> _login(WidgetTester tester) async {
  await tester.enterText(
    find.byType(TextFormField).at(0),
    'driver@example.com',
  );
  await tester.enterText(find.byType(TextFormField).at(1), 'Driver@123');
  await tester.ensureVisible(find.text('Entrar'));
  await tester.tap(find.text('Entrar'));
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
  UserEntity? sessionUser;
  Failure? signUpFailure;
  Failure? forgotPasswordFailure;
  Completer<void>? loginGate;
  int signOutCalls = 0;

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
  Future<Either<Failure, Unit>> signOut() async {
    signOutCalls++;
    return right(unit);
  }

  @override
  Either<Failure, UserEntity?> hasUser() {
    final failure = sessionFailure;
    if (failure != null) {
      return left(failure);
    }
    return right(sessionUser);
  }
}

class _FakeActivityRepository implements ActivityRepository {
  final _activities = <DriverActivity>[];
  final _controller = StreamController<List<DriverActivity>>.broadcast();
  Failure? watchFailure;
  Failure? saveFailure;
  Failure? deleteFailure;
  List<DriverActivity> get activities => List.unmodifiable(_activities);

  Future<void> close() => _controller.close();

  @override
  Stream<Either<Failure, List<DriverActivity>>> watchActivities() async* {
    final failure = watchFailure;
    if (failure != null) {
      yield left(failure);
      return;
    }
    yield right(List.unmodifiable(_activities));
    yield* _controller.stream.map(right);
  }

  @override
  Future<Either<Failure, DriverActivity>> saveActivity(
    DriverActivity activity,
  ) async {
    final failure = saveFailure;
    if (failure != null) return left(failure);
    final saved = activity.id.isEmpty
        ? DriverActivity(
            id: 'test-${_activities.length + 1}',
            kind: activity.kind,
            title: activity.title,
            category: activity.category,
            occurredAt: activity.occurredAt,
            amountCents: activity.amountCents,
            platformFeeCents: activity.platformFeeCents,
            fuelCostCents: activity.fuelCostCents,
            fuelCostPerKmCents: activity.fuelCostPerKmCents,
            distanceKm: activity.distanceKm,
            durationMinutes: activity.durationMinutes,
            origin: activity.origin,
            destination: activity.destination,
            note: activity.note,
          )
        : activity;
    _activities.removeWhere((item) => item.id == saved.id);
    _activities.add(saved);
    _controller.add(List.unmodifiable(_activities));
    return right(saved);
  }

  @override
  Future<Either<Failure, Unit>> deleteActivity(String activityId) async {
    final failure = deleteFailure;
    if (failure != null) return left(failure);
    _activities.removeWhere((item) => item.id == activityId);
    _controller.add(List.unmodifiable(_activities));
    return right(unit);
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:renda_na_rota/core/di/injection_container.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/goals/domain/driver_goal.dart';
import 'package:renda_na_rota/features/goals/domain/goal_period.dart';
import 'package:renda_na_rota/features/goals/presentation/goal_settings_page.dart';
import 'package:renda_na_rota/features/recurring_expenses/domain/recurring_expense.dart';
import 'package:renda_na_rota/features/recurring_expenses/domain/recurring_expense_repository.dart';
import 'package:renda_na_rota/features/recurring_expenses/presentation/recurring_expenses_page.dart';

void main() {
  tearDown(() async => getIt.reset());

  testWidgets('recorrências vazias explicam que o saldo não muda sozinho', (
    tester,
  ) async {
    getIt.registerSingleton<RecurringExpenseRepository>(_RecurringRepository());
    await tester.pumpWidget(const MaterialApp(home: RecurringExpensesPage()));
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma despesa recorrente cadastrada.'), findsOneWidget);
    expect(find.textContaining('não alteram o saldo'), findsOneWidget);
  });

  testWidgets('recorrência vencida aparece em A vencer', (tester) async {
    getIt.registerSingleton<RecurringExpenseRepository>(
      _RecurringRepository([
        _expense(
          'late',
          dueAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
      ]),
    );
    await tester.pumpWidget(const MaterialApp(home: RecurringExpensesPage()));
    await tester.pumpAndSettle();
    expect(find.text('A vencer (1)'), findsOneWidget);
    expect(find.textContaining('Vencida'), findsOneWidget);
    expect(find.text('Marcar como paga'), findsOneWidget);
  });

  testWidgets('recorrência pausada não oferece ações de pagamento', (
    tester,
  ) async {
    getIt.registerSingleton<RecurringExpenseRepository>(
      _RecurringRepository([
        _expense('paused', status: RecurringExpenseStatus.paused),
      ]),
    );
    await tester.pumpWidget(const MaterialApp(home: RecurringExpensesPage()));
    await tester.pumpAndSettle();
    expect(find.text('Pausadas (1)'), findsOneWidget);
    expect(find.text('Marcar como paga'), findsNothing);
    expect(find.text('Pular ocorrência'), findsNothing);
  });

  testWidgets('recorrência arquivada fica em seção separada', (tester) async {
    getIt.registerSingleton<RecurringExpenseRepository>(
      _RecurringRepository([
        _expense('archived', status: RecurringExpenseStatus.archived),
      ]),
    );
    await tester.pumpWidget(const MaterialApp(home: RecurringExpensesPage()));
    await tester.pumpAndSettle();
    expect(find.text('Arquivadas (1)'), findsOneWidget);
    expect(find.text('Marcar como paga'), findsNothing);
  });

  testWidgets('falha da lista mostra ação para tentar novamente', (
    tester,
  ) async {
    final repository = _RecurringRepository()..error = true;
    getIt.registerSingleton<RecurringExpenseRepository>(repository);
    await tester.pumpWidget(const MaterialApp(home: RecurringExpensesPage()));
    await tester.pumpAndSettle();
    expect(find.text('Falha de rede.'), findsOneWidget);
    repository.error = false;
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma despesa recorrente cadastrada.'), findsOneWidget);
  });

  testWidgets('meta exibe valor que falta', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GoalProgressCard(goal: _goal(), balanceCents: 2500),
        ),
      ),
    );
    expect(find.textContaining('Faltam'), findsOneWidget);
    expect(find.textContaining('75,00'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('meta atingida exibe excedente', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GoalProgressCard(goal: _goal(), balanceCents: 12000),
        ),
      ),
    );
    expect(find.textContaining('Meta atingida · excedente'), findsOneWidget);
    expect(find.textContaining('20,00'), findsOneWidget);
  });
}

DriverGoal _goal() => DriverGoal(
  period: GoalPeriod.month,
  targetCents: 10000,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

RecurringExpense _expense(
  String id, {
  DateTime? dueAt,
  RecurringExpenseStatus status = RecurringExpenseStatus.active,
}) {
  final now = DateTime.now();
  return RecurringExpense(
    id: id,
    description: 'Internet',
    amountCents: 9900,
    category: 'Outros',
    frequency: RecurrenceFrequency.monthly,
    dueAt: dueAt ?? now.add(const Duration(days: 3)),
    status: status,
    notify: false,
    createdAt: now,
    updatedAt: now,
  );
}

class _RecurringRepository implements RecurringExpenseRepository {
  _RecurringRepository([this.expenses = const []]);
  List<RecurringExpense> expenses;
  bool error = false;

  @override
  Future<Either<Failure, List<RecurringExpense>>>
  getRecurringExpenses() async => error
      ? left(const ServerFailure(message: 'Falha de rede.'))
      : right(expenses);

  @override
  Future<Either<Failure, RecurringExpense>> saveRecurringExpense(
    RecurringExpense expense,
  ) async => right(expense);

  @override
  Future<Either<Failure, Unit>> setStatus(
    String id,
    RecurringExpenseStatus status,
  ) async => right(unit);

  @override
  Future<Either<Failure, DriverActivity>> confirmPayment({
    required RecurringExpense expense,
    required DateTime dueAt,
    required DateTime paidAt,
    required String note,
  }) async => left(const ServerFailure());

  @override
  Future<Either<Failure, Unit>> skipOccurrence({
    required RecurringExpense expense,
    required DateTime dueAt,
  }) async => right(unit);
}

import 'package:flutter_test/flutter_test.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/custom_options/domain/custom_option.dart';
import 'package:renda_na_rota/features/goals/domain/driver_goal.dart';
import 'package:renda_na_rota/features/goals/domain/goal_period.dart';
import 'package:renda_na_rota/features/recurring_expenses/domain/recurring_expense.dart';
import 'package:renda_na_rota/features/reports/domain/period_report.dart';
import 'package:renda_na_rota/features/vehicles/domain/driver_vehicle.dart';

void main() {
  group('períodos de metas', () {
    final date = DateTime(2026, 12, 2, 17, 30);
    test(
      'começa o dia à meia-noite',
      () => expect(GoalPeriod.day.startFor(date), DateTime(2026, 12, 2)),
    );
    test(
      'fecha o dia no início do dia seguinte',
      () => expect(GoalPeriod.day.endExclusiveFor(date), DateTime(2026, 12, 3)),
    );
    test(
      'começa semana na segunda-feira',
      () => expect(GoalPeriod.week.startFor(date), DateTime(2026, 11, 30)),
    );
    test(
      'fecha semana em sete dias',
      () =>
          expect(GoalPeriod.week.endExclusiveFor(date), DateTime(2026, 12, 7)),
    );
    test(
      'começa mês no primeiro dia',
      () => expect(GoalPeriod.month.startFor(date), DateTime(2026, 12)),
    );
    test(
      'fecha mês no primeiro dia do próximo mês',
      () => expect(GoalPeriod.month.endExclusiveFor(date), DateTime(2027, 1)),
    );
    test(
      'calcula semana cruzando o ano',
      () => expect(
        GoalPeriod.week.startFor(DateTime(2026, 1, 1)),
        DateTime(2025, 12, 29),
      ),
    );
    test(
      'calcula mês de fevereiro em ano bissexto',
      () => expect(
        GoalPeriod.month.endExclusiveFor(DateTime(2028, 2, 29)),
        DateTime(2028, 3),
      ),
    );
    test(
      'cada período tem rótulo',
      () => expect(GoalPeriod.values.map((p) => p.label), [
        'Diária',
        'Semanal',
        'Mensal',
      ]),
    );
  });

  group('metas e progresso', () {
    test(
      'recusa meta nula',
      () => expect(validateGoalTargetCents(null), isNotNull),
    );
    test(
      'recusa meta zero',
      () => expect(validateGoalTargetCents(0), isNotNull),
    );
    test(
      'recusa meta negativa',
      () => expect(validateGoalTargetCents(-1), isNotNull),
    );
    test(
      'aceita meta mínima positiva',
      () => expect(validateGoalTargetCents(1), isNull),
    );
    test(
      'aceita limite de um milhão de reais',
      () => expect(validateGoalTargetCents(maxGoalCents), isNull),
    );
    test(
      'recusa valor além do limite',
      () => expect(validateGoalTargetCents(maxGoalCents + 1), isNotNull),
    );
    test(
      'inicia progresso em zero',
      () => expect(
        const GoalProgress(targetCents: 10000, balanceCents: 0).fraction,
        0,
      ),
    );
    test(
      'calcula metade da meta',
      () => expect(
        const GoalProgress(targetCents: 10000, balanceCents: 5000).fraction,
        0.5,
      ),
    );
    test(
      'limita indicador visual a um',
      () => expect(
        const GoalProgress(targetCents: 10000, balanceCents: 15000).fraction,
        1,
      ),
    );
    test(
      'calcula valor restante',
      () => expect(
        const GoalProgress(
          targetCents: 10000,
          balanceCents: 3500,
        ).remainingCents,
        6500,
      ),
    );
    test(
      'não mostra restante negativo',
      () => expect(
        const GoalProgress(
          targetCents: 10000,
          balanceCents: 12000,
        ).remainingCents,
        0,
      ),
    );
    test(
      'calcula excedente',
      () => expect(
        const GoalProgress(
          targetCents: 10000,
          balanceCents: 12000,
        ).exceededCents,
        2000,
      ),
    );
    test(
      'indica meta atingida no limite',
      () => expect(
        const GoalProgress(targetCents: 10000, balanceCents: 10000).reached,
        isTrue,
      ),
    );
    test(
      'indica meta pendente abaixo do limite',
      () => expect(
        const GoalProgress(targetCents: 10000, balanceCents: 9999).reached,
        isFalse,
      ),
    );
  });

  group('opções personalizadas', () {
    test(
      'normaliza espaços e caixa',
      () => expect(
        CustomOption.normalize('  Minha Plataforma  '),
        'minha plataforma',
      ),
    );
    test(
      'recusa nome vazio',
      () => expect(CustomOption.validateName('   '), isNotNull),
    );
    test(
      'aceita nome de um caractere',
      () => expect(CustomOption.validateName('X'), isNull),
    );
    test(
      'aceita nome com 40 caracteres',
      () => expect(CustomOption.validateName('x' * 40), isNull),
    );
    test(
      'recusa nome com mais de 40 caracteres',
      () => expect(CustomOption.validateName('x' * 41), isNotNull),
    );
    test(
      'preserva plataformas padrão',
      () => expect(defaultPlatforms, containsAll(['Uber', '99', 'Particular'])),
    );
    test(
      'preserva categorias padrão',
      () => expect(
        defaultExpenseCategories,
        containsAll([
          'Combustível',
          'Alimentação',
          'Manutenção',
          'Lavagem',
          'Outros',
        ]),
      ),
    );
    test(
      'limita opções adicionais a vinte',
      () => expect(maxCustomOptionsPerType, 20),
    );
  });

  group('veículos', () {
    test(
      'recusa nome vazio',
      () => expect(DriverVehicle.validateName(' '), isNotNull),
    );
    test(
      'aceita nome de um caractere',
      () => expect(DriverVehicle.validateName('A'), isNull),
    );
    test(
      'aceita nome de 40 caracteres',
      () => expect(DriverVehicle.validateName('c' * 40), isNull),
    );
    test(
      'recusa nome acima de 40 caracteres',
      () => expect(DriverVehicle.validateName('c' * 41), isNotNull),
    );
    test(
      'usa 50 centavos por km como padrão',
      () => expect(defaultFuelCostPerKmCents, 50),
    );
    test('limita dez veículos ativos', () => expect(maxActiveVehicles, 10));
  });

  group('datas de despesas recorrentes', () {
    test(
      'avança recorrência semanal em sete dias',
      () => expect(
        nextOccurrence(DateTime(2026, 12, 2, 9), RecurrenceFrequency.weekly),
        DateTime(2026, 12, 9, 9),
      ),
    );
    test(
      'mantém horário semanal',
      () => expect(
        nextOccurrence(
          DateTime(2026, 12, 2, 21, 45),
          RecurrenceFrequency.weekly,
        ).hour,
        21,
      ),
    );
    test(
      'avança recorrência mensal simples',
      () => expect(
        nextOccurrence(DateTime(2026, 4, 15), RecurrenceFrequency.monthly),
        DateTime(2026, 5, 15),
      ),
    );
    test(
      'limita dia 31 ao fim de fevereiro',
      () => expect(
        nextOccurrence(
          DateTime(2027, 1, 31),
          RecurrenceFrequency.monthly,
          billingDay: 31,
        ),
        DateTime(2027, 2, 28),
      ),
    );
    test(
      'volta ao dia 31 depois do mês curto',
      () => expect(
        nextOccurrence(
          DateTime(2027, 2, 28),
          RecurrenceFrequency.monthly,
          billingDay: 31,
        ),
        DateTime(2027, 3, 31),
      ),
    );
    test(
      'usa dia 29 em fevereiro bissexto',
      () => expect(
        nextOccurrence(
          DateTime(2028, 1, 29),
          RecurrenceFrequency.monthly,
          billingDay: 31,
        ),
        DateTime(2028, 2, 29),
      ),
    );
    test(
      'avança de dezembro para janeiro',
      () => expect(
        nextOccurrence(
          DateTime(2026, 12, 31),
          RecurrenceFrequency.monthly,
          billingDay: 31,
        ),
        DateTime(2027, 1, 31),
      ),
    );
    test(
      'avança recorrência anual',
      () => expect(
        nextOccurrence(DateTime(2026, 6, 2), RecurrenceFrequency.yearly),
        DateTime(2027, 6, 2),
      ),
    );
    test(
      'mantém dia de aniversário bissexto no ano seguinte',
      () => expect(
        nextOccurrence(
          DateTime(2028, 2, 29),
          RecurrenceFrequency.yearly,
          billingDay: 29,
          billingMonth: 2,
        ),
        DateTime(2029, 2, 28),
      ),
    );
    test(
      'volta ao dia 29 no próximo ano bissexto',
      () => expect(
        nextOccurrence(
          DateTime(2029, 2, 28),
          RecurrenceFrequency.yearly,
          billingDay: 29,
          billingMonth: 2,
        ),
        DateTime(2030, 2, 28),
      ),
    );
  });

  group('relatórios', () {
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    final trip = DriverActivity(
      id: 'trip',
      kind: ActivityKind.trip,
      title: 'Corrida',
      category: 'Uber',
      occurredAt: day.add(const Duration(hours: 9)),
      amountCents: 10000,
      platformFeeCents: 1000,
      fuelCostCents: 2000,
      distanceKm: 10,
      durationMinutes: 30,
      vehicleId: 'car-1',
    );
    final expense = DriverActivity(
      id: 'fuel',
      kind: ActivityKind.expense,
      title: 'Combustível',
      category: 'Combustível',
      occurredAt: day.add(const Duration(hours: 12)),
      amountCents: 2500,
    );
    final yesterday = DriverActivity(
      id: 'old',
      kind: ActivityKind.expense,
      title: 'Ontem',
      category: 'Outros',
      occurredAt: day.subtract(const Duration(days: 1)),
      amountCents: 100,
    );
    ReportFilters filters(
      DateTime start,
      DateTime end, {
      ReportKind kind = ReportKind.all,
      String? category,
      String? vehicle,
    }) => ReportFilters(
      start: start,
      end: end,
      kind: kind,
      category: category,
      vehicleId: vehicle,
    );
    test(
      'inclui limite inicial e final por dia',
      () => expect(
        calculatePeriodReport(
          activities: [trip, expense, yesterday],
          filters: filters(day, day),
        ).activities.map((a) => a.id),
        ['trip', 'fuel'],
      ),
    );
    test(
      'filtra apenas corridas',
      () => expect(
        calculatePeriodReport(
          activities: [trip, expense],
          filters: filters(day, day, kind: ReportKind.trips),
        ).activities.map((a) => a.id),
        ['trip'],
      ),
    );
    test(
      'filtra apenas despesas',
      () => expect(
        calculatePeriodReport(
          activities: [trip, expense],
          filters: filters(day, day, kind: ReportKind.expenses),
        ).activities.map((a) => a.id),
        ['fuel'],
      ),
    );
    test(
      'filtra categoria',
      () => expect(
        calculatePeriodReport(
          activities: [trip, expense],
          filters: filters(day, day, category: 'Combustível'),
        ).activities.single.id,
        'fuel',
      ),
    );
    test(
      'filtra veículo',
      () => expect(
        calculatePeriodReport(
          activities: [trip, expense],
          filters: filters(day, day, vehicle: 'car-1'),
        ).activities.single.id,
        'trip',
      ),
    );
    test(
      'filtra atividades sem veículo',
      () => expect(
        calculatePeriodReport(
          activities: [trip, expense],
          filters: filters(day, day, vehicle: ''),
        ).activities.single.id,
        'fuel',
      ),
    );
    test('preenche dias sem atividade com zero', () {
      final report = calculatePeriodReport(
        activities: [trip],
        filters: filters(day.subtract(const Duration(days: 1)), day),
      );
      expect(report.days, hasLength(2));
      expect(report.days.first.netCents, 0);
      expect(report.days.last.tripCount, 1);
    });
    test('calcula os totais em centavos', () {
      final report = calculatePeriodReport(
        activities: [trip, expense],
        filters: filters(day, day),
      );
      expect(report.grossCents, 10000);
      expect(report.platformFeeCents, 1000);
      expect(report.fuelCostCents, 2000);
      expect(report.expensesCents, 2500);
      expect(report.netCents, 4500);
      expect(report.tripCount, 1);
      expect(report.distanceKm, 10);
      expect(report.durationMinutes, 30);
    });
    test(
      'calcula contagem de dias incluindo começo e fim',
      () => expect(filters(day, day.add(const Duration(days: 2))).dayCount, 3),
    );
    test(
      'recusa data inicial depois da final',
      () => expect(
        filters(day, day.subtract(const Duration(days: 1))).validationError,
        isNotNull,
      ),
    );
    test(
      'recusa período acima de 366 dias',
      () => expect(
        filters(day.subtract(const Duration(days: 366)), day).validationError,
        isNotNull,
      ),
    );
    test(
      'recusa data futura',
      () => expect(
        filters(day, day.add(const Duration(days: 1))).validationError,
        isNotNull,
      ),
    );
    test(
      'retorna mensagem para intervalo inválido no cálculo',
      () => expect(
        () => calculatePeriodReport(
          activities: [],
          filters: filters(day.add(const Duration(days: 1)), day),
        ),
        throwsArgumentError,
      ),
    );
  });
}

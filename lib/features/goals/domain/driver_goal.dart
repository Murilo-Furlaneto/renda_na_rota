import 'package:equatable/equatable.dart';
import 'package:renda_na_rota/features/goals/domain/goal_period.dart';

class DriverGoal extends Equatable {
  const DriverGoal({
    required this.period,
    required this.targetCents,
    required this.createdAt,
    required this.updatedAt,
  });

  final GoalPeriod period;
  final int targetCents;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [period, targetCents, createdAt, updatedAt];
}

class GoalProgress extends Equatable {
  const GoalProgress({required this.targetCents, required this.balanceCents});

  final int targetCents;
  final int balanceCents;

  double get fraction => (balanceCents / targetCents).clamp(0.0, 1.0);
  int get remainingCents => (targetCents - balanceCents).clamp(0, targetCents);
  int get exceededCents => (balanceCents - targetCents).clamp(0, 1 << 62);
  bool get reached => balanceCents >= targetCents;

  @override
  List<Object?> get props => [targetCents, balanceCents];
}

const maxGoalCents = 100000000;

String? validateGoalTargetCents(int? cents) {
  if (cents == null || cents <= 0) {
    return 'Informe uma meta maior que zero.';
  }
  if (cents > maxGoalCents) {
    return 'A meta não pode passar de R\$ 1.000.000,00.';
  }
  return null;
}

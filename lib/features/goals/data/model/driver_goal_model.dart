import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:renda_na_rota/features/goals/domain/driver_goal.dart';
import 'package:renda_na_rota/features/goals/domain/goal_period.dart';

class DriverGoalModel extends DriverGoal {
  const DriverGoalModel({
    required super.period,
    required super.targetCents,
    required super.createdAt,
    required super.updatedAt,
  });

  factory DriverGoalModel.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    if (data == null) throw FormatException('Meta sem conteúdo.');
    final periodName = data['period'] as String? ?? document.id;
    final period = GoalPeriod.values.firstWhere(
      (value) => value.name == periodName,
      orElse: () => throw const FormatException('Período de meta inválido.'),
    );
    final createdAt = data['createdAt'];
    final updatedAt = data['updatedAt'];
    if (createdAt is! Timestamp || updatedAt is! Timestamp) {
      throw const FormatException('Datas da meta inválidas.');
    }
    return DriverGoalModel(
      period: period,
      targetCents: data['targetCents'] as int,
      createdAt: createdAt.toDate().toLocal(),
      updatedAt: updatedAt.toDate().toLocal(),
    );
  }

  Map<String, Object?> toMap() => {
    'period': period.name,
    'targetCents': targetCents,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': Timestamp.fromDate(updatedAt),
  };
}

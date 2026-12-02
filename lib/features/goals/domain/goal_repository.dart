import 'package:fpdart/fpdart.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/features/goals/domain/driver_goal.dart';
import 'package:renda_na_rota/features/goals/domain/goal_period.dart';

abstract interface class GoalRepository {
  Future<Either<Failure, List<DriverGoal>>> getGoals();
  Future<Either<Failure, Unit>> saveGoal(DriverGoal goal);
  Future<Either<Failure, Unit>> deleteGoal(GoalPeriod period);
}

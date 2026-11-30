import 'package:fpdart/fpdart.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';

abstract interface class ActivityRepository {
  Stream<Either<Failure, List<DriverActivity>>> watchActivities();
  Future<Either<Failure, DriverActivity>> saveActivity(DriverActivity activity);
  Future<Either<Failure, Unit>> deleteActivity(String activityId);
}

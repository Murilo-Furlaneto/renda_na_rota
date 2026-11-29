import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';

abstract interface class ActivityRepository {
  Stream<List<DriverActivity>> watchActivities();
  Future<DriverActivity> saveActivity(DriverActivity activity);
  Future<void> deleteActivity(String activityId);
}

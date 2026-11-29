import 'package:equatable/equatable.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/activities/domain/enum/activity_period.dart';

sealed class ActivityEvent extends Equatable {
  const ActivityEvent();

  @override
  List<Object> get props => [];
}

final class ActivitiesStarted extends ActivityEvent {
  const ActivitiesStarted();
}

final class ActivityPeriodChanged extends ActivityEvent {
  const ActivityPeriodChanged(this.period);

  final ActivityPeriod period;

  @override
  List<Object> get props => [period];
}

final class ActivityFilterChanged extends ActivityEvent {
  const ActivityFilterChanged(this.filter);

  final ActivityFilter filter;

  @override
  List<Object> get props => [filter];
}

final class ActivitySaved extends ActivityEvent {
  const ActivitySaved(this.activity);

  final DriverActivity activity;

  @override
  List<Object> get props => [activity];
}

final class ActivityDeleted extends ActivityEvent {
  const ActivityDeleted(this.activityId);

  final String activityId;

  @override
  List<Object> get props => [activityId];
}

final class ActivitiesStreamUpdated extends ActivityEvent {
  const ActivitiesStreamUpdated(this.activities);

  final List<DriverActivity> activities;

  @override
  List<Object> get props => [activities];
}

final class ActivitiesStreamFailed extends ActivityEvent {
  const ActivitiesStreamFailed(this.failure);

  final Object failure;

  @override
  List<Object> get props => [failure];
}

final class ActivityMutationCompleted extends ActivityEvent {
  const ActivityMutationCompleted();
}

final class ActivityMutationFailed extends ActivityEvent {
  const ActivityMutationFailed(this.failure);

  final Object failure;

  @override
  List<Object> get props => [failure];
}

final class ActivityMutationFeedbackCleared extends ActivityEvent {
  const ActivityMutationFeedbackCleared();
}

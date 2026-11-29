import 'package:equatable/equatable.dart';
import 'package:renda_na_rota/features/dashboard/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/dashboard/domain/enum/dashboard_period.dart';

sealed class DashboardEvent extends Equatable {
  const DashboardEvent();

  @override
  List<Object> get props => [];
}

final class DashboardStarted extends DashboardEvent {
  const DashboardStarted();
}

final class DashboardPeriodChanged extends DashboardEvent {
  const DashboardPeriodChanged(this.period);

  final DashboardPeriod period;

  @override
  List<Object> get props => [period];
}

final class DashboardFilterChanged extends DashboardEvent {
  const DashboardFilterChanged(this.filter);

  final ActivityFilter filter;

  @override
  List<Object> get props => [filter];
}

final class DashboardActivitySaved extends DashboardEvent {
  const DashboardActivitySaved(this.activity);

  final DriverActivity activity;

  @override
  List<Object> get props => [activity];
}

final class DashboardActivityDeleted extends DashboardEvent {
  const DashboardActivityDeleted(this.activityId);

  final String activityId;

  @override
  List<Object> get props => [activityId];
}

final class DashboardActivityStreamUpdated extends DashboardEvent {
  const DashboardActivityStreamUpdated(this.activities);

  final List<DriverActivity> activities;

  @override
  List<Object> get props => [activities];
}

final class DashboardActivityStreamFailed extends DashboardEvent {
  const DashboardActivityStreamFailed(this.failure);

  final Object failure;

  @override
  List<Object> get props => [failure];
}

final class DashboardMutationCompleted extends DashboardEvent {
  const DashboardMutationCompleted();
}

final class DashboardMutationFailed extends DashboardEvent {
  const DashboardMutationFailed(this.failure);

  final Object failure;

  @override
  List<Object> get props => [failure];
}

final class DashboardMutationFeedbackCleared extends DashboardEvent {
  const DashboardMutationFeedbackCleared();
}

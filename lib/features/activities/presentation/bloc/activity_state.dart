import 'package:equatable/equatable.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/activities/domain/enum/activity_period.dart';

enum ActivityLoadStatus { initial, loading, loaded, failure }

enum ActivityMutationStatus { idle, loading, success, failure }

enum ActivityMutationType { save, delete }

class ActivityState extends Equatable {
  const ActivityState({
    this.loadStatus = ActivityLoadStatus.initial,
    this.mutationStatus = ActivityMutationStatus.idle,
    this.mutationType,
    this.activities = const [],
    this.period = ActivityPeriod.today,
    this.filter = ActivityFilter.all,
    this.failure,
    this.mutationFailure,
  });

  final ActivityLoadStatus loadStatus;
  final ActivityMutationStatus mutationStatus;
  final ActivityMutationType? mutationType;
  final List<DriverActivity> activities;
  final ActivityPeriod period;
  final ActivityFilter filter;
  final Failure? failure;
  final Failure? mutationFailure;

  ActivityState copyWith({
    ActivityLoadStatus? loadStatus,
    ActivityMutationStatus? mutationStatus,
    ActivityMutationType? mutationType,
    List<DriverActivity>? activities,
    ActivityPeriod? period,
    ActivityFilter? filter,
    Failure? failure,
    Failure? mutationFailure,
    bool clearFailure = false,
    bool clearMutationFailure = false,
    bool clearMutationType = false,
  }) {
    return ActivityState(
      loadStatus: loadStatus ?? this.loadStatus,
      mutationStatus: mutationStatus ?? this.mutationStatus,
      mutationType: clearMutationType
          ? null
          : mutationType ?? this.mutationType,
      activities: activities ?? this.activities,
      period: period ?? this.period,
      filter: filter ?? this.filter,
      failure: clearFailure ? null : failure ?? this.failure,
      mutationFailure: clearMutationFailure
          ? null
          : mutationFailure ?? this.mutationFailure,
    );
  }

  @override
  List<Object?> get props => [
    loadStatus,
    mutationStatus,
    mutationType,
    activities,
    period,
    filter,
    failure,
    mutationFailure,
  ];
}

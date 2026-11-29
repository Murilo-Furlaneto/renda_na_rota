import 'package:equatable/equatable.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/features/dashboard/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/dashboard/domain/enum/dashboard_period.dart';

enum DashboardLoadStatus { initial, loading, loaded, failure }

enum DashboardMutationStatus { idle, loading, success, failure }

enum DashboardMutationType { save, delete }

class DashboardState extends Equatable {
  const DashboardState({
    this.loadStatus = DashboardLoadStatus.initial,
    this.mutationStatus = DashboardMutationStatus.idle,
    this.mutationType,
    this.activities = const [],
    this.period = DashboardPeriod.today,
    this.filter = ActivityFilter.all,
    this.failure,
    this.mutationFailure,
  });

  final DashboardLoadStatus loadStatus;
  final DashboardMutationStatus mutationStatus;
  final DashboardMutationType? mutationType;
  final List<DriverActivity> activities;
  final DashboardPeriod period;
  final ActivityFilter filter;
  final Failure? failure;
  final Failure? mutationFailure;

  DashboardState copyWith({
    DashboardLoadStatus? loadStatus,
    DashboardMutationStatus? mutationStatus,
    DashboardMutationType? mutationType,
    List<DriverActivity>? activities,
    DashboardPeriod? period,
    ActivityFilter? filter,
    Failure? failure,
    Failure? mutationFailure,
    bool clearFailure = false,
    bool clearMutationFailure = false,
    bool clearMutationType = false,
  }) {
    return DashboardState(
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

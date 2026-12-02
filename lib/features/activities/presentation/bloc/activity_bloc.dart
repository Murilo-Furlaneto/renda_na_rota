import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:renda_na_rota/features/activities/domain/repository/activity_repository.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_event.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_state.dart';

class ActivityBloc extends Bloc<ActivityEvent, ActivityState> {
  ActivityBloc(this._repository) : super(const ActivityState()) {
    on<ActivitiesStarted>(_onStarted);
    on<ActivitiesRetryRequested>((event, emit) async {
      await _activitiesSubscription?.cancel();
      _activitiesSubscription = null;
      _onStarted(const ActivitiesStarted(), emit);
    });
    on<ActivitiesStreamUpdated>(
      (event, emit) => emit(
        state.copyWith(
          loadStatus: ActivityLoadStatus.loaded,
          activities: event.activities,
          clearFailure: true,
        ),
      ),
    );
    on<ActivitiesStreamFailed>(
      (event, emit) => emit(
        state.copyWith(
          loadStatus: ActivityLoadStatus.failure,
          failure: event.failure,
        ),
      ),
    );
    on<ActivityPeriodChanged>(
      (event, emit) => emit(state.copyWith(period: event.period)),
    );
    on<ActivityFilterChanged>(
      (event, emit) => emit(state.copyWith(filter: event.filter)),
    );
    on<ActivitySaved>(_onActivitySaved);
    on<ActivityDeleted>(_onActivityDeleted);
    on<ActivityMutationFeedbackCleared>(
      (event, emit) => emit(
        state.copyWith(
          mutationStatus: ActivityMutationStatus.idle,
          clearMutationFailure: true,
          clearMutationType: true,
        ),
      ),
    );
  }

  final ActivityRepository _repository;
  StreamSubscription? _activitiesSubscription;

  void _onStarted(ActivitiesStarted event, Emitter<ActivityState> emit) {
    if (_activitiesSubscription != null) return;
    emit(state.copyWith(loadStatus: ActivityLoadStatus.loading));
    _activitiesSubscription = _repository.watchActivities().listen(
      (result) => result.fold(
        (failure) => add(ActivitiesStreamFailed(failure)),
        (activities) => add(ActivitiesStreamUpdated(activities)),
      ),
    );
  }

  Future<void> _onActivitySaved(
    ActivitySaved event,
    Emitter<ActivityState> emit,
  ) async {
    if (state.mutationStatus == ActivityMutationStatus.loading) return;
    emit(
      state.copyWith(
        mutationStatus: ActivityMutationStatus.loading,
        mutationType: ActivityMutationType.save,
        clearMutationFailure: true,
      ),
    );
    final result = await _repository.saveActivity(event.activity);
    if (emit.isDone) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          mutationStatus: ActivityMutationStatus.failure,
          mutationFailure: failure,
        ),
      ),
      (_) =>
          emit(state.copyWith(mutationStatus: ActivityMutationStatus.success)),
    );
  }

  Future<void> _onActivityDeleted(
    ActivityDeleted event,
    Emitter<ActivityState> emit,
  ) async {
    if (state.mutationStatus == ActivityMutationStatus.loading) return;
    emit(
      state.copyWith(
        mutationStatus: ActivityMutationStatus.loading,
        mutationType: ActivityMutationType.delete,
        clearMutationFailure: true,
      ),
    );
    final result = await _repository.deleteActivity(event.activityId);
    if (emit.isDone) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          mutationStatus: ActivityMutationStatus.failure,
          mutationFailure: failure,
        ),
      ),
      (_) =>
          emit(state.copyWith(mutationStatus: ActivityMutationStatus.success)),
    );
  }

  @override
  Future<void> close() async {
    await _activitiesSubscription?.cancel();
    return super.close();
  }
}

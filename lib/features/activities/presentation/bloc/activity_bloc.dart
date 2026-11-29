import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/core/log/app_logger.dart';
import 'package:renda_na_rota/features/activities/domain/repository/activity_repository.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_event.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_state.dart';

class ActivityBloc extends Bloc<ActivityEvent, ActivityState> {
  ActivityBloc(this._repository) : super(const ActivityState()) {
    on<ActivitiesStarted>(_onStarted);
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
          failure: _toFailure(event.failure),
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
    on<ActivityMutationCompleted>(
      (event, emit) => emit(
        state.copyWith(
          mutationStatus: ActivityMutationStatus.success,
          clearMutationFailure: true,
        ),
      ),
    );
    on<ActivityMutationFailed>(
      (event, emit) => emit(
        state.copyWith(
          mutationStatus: ActivityMutationStatus.failure,
          mutationFailure: _toFailure(event.failure),
        ),
      ),
    );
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
      (activities) => add(ActivitiesStreamUpdated(activities)),
      onError: (Object error, StackTrace stackTrace) {
        AppLogger.error('ActivityBloc: Erro ao carregar lançamentos: $error');
        add(ActivitiesStreamFailed(error));
      },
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
    try {
      await _repository.saveActivity(event.activity);
      if (!emit.isDone) {
        emit(state.copyWith(mutationStatus: ActivityMutationStatus.success));
      }
    } catch (error, stackTrace) {
      AppLogger.error('ActivityBloc: Erro ao salvar lançamento: $error');
      AppLogger.error(stackTrace.toString());
      if (!emit.isDone) {
        emit(
          state.copyWith(
            mutationStatus: ActivityMutationStatus.failure,
            mutationFailure: _toFailure(error),
          ),
        );
      }
    }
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
    try {
      await _repository.deleteActivity(event.activityId);
      if (!emit.isDone) {
        emit(state.copyWith(mutationStatus: ActivityMutationStatus.success));
      }
    } catch (error, stackTrace) {
      AppLogger.error('ActivityBloc: Erro ao excluir lançamento: $error');
      AppLogger.error(stackTrace.toString());
      if (!emit.isDone) {
        emit(
          state.copyWith(
            mutationStatus: ActivityMutationStatus.failure,
            mutationFailure: _toFailure(error),
          ),
        );
      }
    }
  }

  Failure _toFailure(Object error) {
    if (error is Failure) return error;
    if (error is FirebaseException) {
      return ServerFailure(
        message: 'Erro ao acessar os lançamentos. Tente novamente.',
      );
    }
    return UnknownFailure(
      message: 'Não foi possível concluir a operação. Tente novamente.',
    );
  }

  @override
  Future<void> close() async {
    await _activitiesSubscription?.cancel();
    return super.close();
  }
}

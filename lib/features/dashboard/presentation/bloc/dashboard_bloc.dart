import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/core/log/app_logger.dart';
import 'package:renda_na_rota/features/dashboard/domain/repository/activity_repository.dart';
import 'package:renda_na_rota/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:renda_na_rota/features/dashboard/presentation/bloc/dashboard_state.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  DashboardBloc(this._repository) : super(const DashboardState()) {
    on<DashboardStarted>(_onStarted);
    on<DashboardActivityStreamUpdated>(
      (event, emit) => emit(
        state.copyWith(
          loadStatus: DashboardLoadStatus.loaded,
          activities: event.activities,
          clearFailure: true,
        ),
      ),
    );
    on<DashboardActivityStreamFailed>(
      (event, emit) => emit(
        state.copyWith(
          loadStatus: DashboardLoadStatus.failure,
          failure: _toFailure(event.failure),
        ),
      ),
    );
    on<DashboardPeriodChanged>(
      (event, emit) => emit(state.copyWith(period: event.period)),
    );
    on<DashboardFilterChanged>(
      (event, emit) => emit(state.copyWith(filter: event.filter)),
    );
    on<DashboardActivitySaved>(_onActivitySaved);
    on<DashboardActivityDeleted>(_onActivityDeleted);
    on<DashboardMutationCompleted>(
      (event, emit) => emit(
        state.copyWith(
          mutationStatus: DashboardMutationStatus.success,
          clearMutationFailure: true,
        ),
      ),
    );
    on<DashboardMutationFailed>(
      (event, emit) => emit(
        state.copyWith(
          mutationStatus: DashboardMutationStatus.failure,
          mutationFailure: _toFailure(event.failure),
        ),
      ),
    );
    on<DashboardMutationFeedbackCleared>(
      (event, emit) => emit(
        state.copyWith(
          mutationStatus: DashboardMutationStatus.idle,
          clearMutationFailure: true,
          clearMutationType: true,
        ),
      ),
    );
  }

  final ActivityRepository _repository;
  StreamSubscription? _activitiesSubscription;

  void _onStarted(DashboardStarted event, Emitter<DashboardState> emit) {
    if (_activitiesSubscription != null) return;
    emit(state.copyWith(loadStatus: DashboardLoadStatus.loading));
    _activitiesSubscription = _repository.watchActivities().listen(
      (activities) => add(DashboardActivityStreamUpdated(activities)),
      onError: (Object error, StackTrace stackTrace) {
        AppLogger.error('DashboardBloc: Erro ao carregar lançamentos: $error');
        add(DashboardActivityStreamFailed(error));
      },
    );
  }

  Future<void> _onActivitySaved(
    DashboardActivitySaved event,
    Emitter<DashboardState> emit,
  ) async {
    if (state.mutationStatus == DashboardMutationStatus.loading) return;
    emit(
      state.copyWith(
        mutationStatus: DashboardMutationStatus.loading,
        mutationType: DashboardMutationType.save,
        clearMutationFailure: true,
      ),
    );
    try {
      await _repository.saveActivity(event.activity);
      if (!emit.isDone) {
        emit(state.copyWith(mutationStatus: DashboardMutationStatus.success));
      }
    } catch (error, stackTrace) {
      AppLogger.error('DashboardBloc: Erro ao salvar lançamento: $error');
      AppLogger.error(stackTrace.toString());
      if (!emit.isDone) {
        emit(
          state.copyWith(
            mutationStatus: DashboardMutationStatus.failure,
            mutationFailure: _toFailure(error),
          ),
        );
      }
    }
  }

  Future<void> _onActivityDeleted(
    DashboardActivityDeleted event,
    Emitter<DashboardState> emit,
  ) async {
    if (state.mutationStatus == DashboardMutationStatus.loading) return;
    emit(
      state.copyWith(
        mutationStatus: DashboardMutationStatus.loading,
        mutationType: DashboardMutationType.delete,
        clearMutationFailure: true,
      ),
    );
    try {
      await _repository.deleteActivity(event.activityId);
      if (!emit.isDone) {
        emit(state.copyWith(mutationStatus: DashboardMutationStatus.success));
      }
    } catch (error, stackTrace) {
      AppLogger.error('DashboardBloc: Erro ao excluir lançamento: $error');
      AppLogger.error(stackTrace.toString());
      if (!emit.isDone) {
        emit(
          state.copyWith(
            mutationStatus: DashboardMutationStatus.failure,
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

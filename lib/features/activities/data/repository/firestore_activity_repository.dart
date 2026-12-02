import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/core/log/app_logger.dart';
import 'package:renda_na_rota/features/activities/data/model/driver_activity_model.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/activities/domain/repository/activity_repository.dart';

class FirestoreActivityRepository implements ActivityRepository {
  FirestoreActivityRepository(this._firestore, this._firebaseAuth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;

  static const _className = 'FirestoreActivityRepository';

  CollectionReference<Map<String, dynamic>> get _activities {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw StateError(
        'É necessário estar autenticado para ver os lançamentos.',
      );
    }
    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('activities');
  }

  @override
  Stream<Either<Failure, List<DriverActivity>>> watchActivities() async* {
    AppLogger.info('$_className: Iniciando observação de lançamentos.');
    try {
      await for (final snapshot
          in _activities.orderBy('occurredAt', descending: true).snapshots()) {
        try {
          final activities = snapshot.docs
              .map(DriverActivityModel.fromDocument)
              .toList(growable: false);
          AppLogger.debug(
            '$_className: ${activities.length} lançamento(s) recebido(s).',
          );
          yield right(activities);
        } on Object catch (error, stackTrace) {
          AppLogger.error(
            '$_className: Erro ao interpretar lançamentos.',
            error,
            stackTrace,
          );
          yield left(_toFailure(error));
        }
      }
    } on Object catch (error, stackTrace) {
      AppLogger.error(
        '$_className: Erro ao observar lançamentos.',
        error,
        stackTrace,
      );
      yield left(_toFailure(error));
    }
  }

  @override
  Future<Either<Failure, DriverActivity>> saveActivity(
    DriverActivity activity,
  ) async {
    AppLogger.info('$_className: Salvando lançamento.');
    try {
      final document = activity.id.isEmpty
          ? _activities.doc()
          : _activities.doc(activity.id);
      final model = DriverActivityModel(
        id: document.id,
        kind: activity.kind,
        title: activity.title,
        category: activity.category,
        occurredAt: activity.occurredAt,
        amountCents: activity.amountCents,
        platformFeeCents: activity.platformFeeCents,
        fuelCostCents: activity.fuelCostCents,
        fuelCostPerKmCents: activity.fuelCostPerKmCents,
        distanceKm: activity.distanceKm,
        durationMinutes: activity.durationMinutes,
        origin: activity.origin,
        destination: activity.destination,
        note: activity.note,
        optionId: activity.optionId,
        vehicleId: activity.vehicleId,
        vehicleNameSnapshot: activity.vehicleNameSnapshot,
        recurringExpenseId: activity.recurringExpenseId,
        recurrenceOccurrenceKey: activity.recurrenceOccurrenceKey,
      );
      await document.set(model.toMap());
      AppLogger.debug('$_className: Lançamento salvo com sucesso.');
      return right(model);
    } on Object catch (error, stackTrace) {
      AppLogger.error(
        '$_className: Erro ao salvar lançamento.',
        error,
        stackTrace,
      );
      return left(_toFailure(error));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteActivity(String activityId) async {
    AppLogger.info('$_className: Excluindo lançamento.');
    try {
      await _activities.doc(activityId).delete();
      AppLogger.debug('$_className: Lançamento excluído com sucesso.');
      return right(unit);
    } on Object catch (error, stackTrace) {
      AppLogger.error(
        '$_className: Erro ao excluir lançamento.',
        error,
        stackTrace,
      );
      return left(_toFailure(error));
    }
  }

  Failure _toFailure(Object error) {
    if (error is FirebaseException) {
      return const ServerFailure(
        message: 'Erro ao acessar os lançamentos. Tente novamente.',
      );
    }
    if (error is StateError) {
      return const AuthFailure(
        message: 'É necessário estar autenticado para ver os lançamentos.',
      );
    }
    if (error is FormatException || error is TypeError) {
      return const CacheFailure(
        message: 'Os dados de um lançamento são inválidos.',
      );
    }
    return const UnknownFailure(
      message: 'Não foi possível concluir a operação. Tente novamente.',
    );
  }
}

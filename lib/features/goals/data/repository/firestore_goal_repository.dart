import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/core/log/app_logger.dart';
import 'package:renda_na_rota/features/goals/data/model/driver_goal_model.dart';
import 'package:renda_na_rota/features/goals/domain/driver_goal.dart';
import 'package:renda_na_rota/features/goals/domain/goal_period.dart';
import 'package:renda_na_rota/features/goals/domain/goal_repository.dart';

class FirestoreGoalRepository implements GoalRepository {
  FirestoreGoalRepository(this._firestore, this._auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _goals {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Faça login para acessar suas metas.');
    return _firestore.collection('users').doc(user.uid).collection('goals');
  }

  @override
  Future<Either<Failure, List<DriverGoal>>> getGoals() async {
    AppLogger.info('FirestoreGoalRepository: carregando metas.');
    try {
      final snapshot = await _goals.get();
      return right(snapshot.docs.map(DriverGoalModel.fromDocument).toList());
    } on Object catch (error, stackTrace) {
      AppLogger.error('FirestoreGoalRepository: falha ao carregar metas.', error, stackTrace);
      return left(_failure(error));
    }
  }

  @override
  Future<Either<Failure, Unit>> saveGoal(DriverGoal goal) async {
    final validation = validateGoalTargetCents(goal.targetCents);
    if (validation != null) return left(const ValidationFailure(message: 'Informe uma meta válida.'));
    AppLogger.info('FirestoreGoalRepository: salvando meta ${goal.period.name}.');
    try {
      await _goals.doc(goal.period.name).set(DriverGoalModel(
        period: goal.period,
        targetCents: goal.targetCents,
        createdAt: goal.createdAt,
        updatedAt: goal.updatedAt,
      ).toMap(), SetOptions(merge: true));
      return right(unit);
    } on Object catch (error, stackTrace) {
      AppLogger.error('FirestoreGoalRepository: falha ao salvar meta.', error, stackTrace);
      return left(_failure(error));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteGoal(GoalPeriod period) async {
    try {
      await _goals.doc(period.name).delete();
      return right(unit);
    } on Object catch (error, stackTrace) {
      AppLogger.error('FirestoreGoalRepository: falha ao remover meta.', error, stackTrace);
      return left(_failure(error));
    }
  }

  Failure _failure(Object error) {
    if (error is StateError) return const AuthFailure(message: 'Faça login para acessar suas metas.');
    if (error is FirebaseException) return const ServerFailure(message: 'Não foi possível acessar as metas. Tente novamente.');
    return const UnknownFailure(message: 'Não foi possível concluir a operação.');
  }
}

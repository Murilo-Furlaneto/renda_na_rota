import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/core/log/app_logger.dart';
import 'package:renda_na_rota/features/activities/data/model/driver_activity_model.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/recurring_expenses/data/model/recurring_expense_model.dart';
import 'package:renda_na_rota/features/recurring_expenses/domain/recurring_expense.dart';
import 'package:renda_na_rota/features/recurring_expenses/domain/recurring_expense_repository.dart';

class FirestoreRecurringExpenseRepository implements RecurringExpenseRepository {
  FirestoreRecurringExpenseRepository(this._firestore, this._auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  DocumentReference<Map<String, dynamic>> _userDocument() {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Faça login para acessar despesas recorrentes.');
    return _firestore.collection('users').doc(user.uid);
  }

  CollectionReference<Map<String, dynamic>> get _expenses =>
      _userDocument().collection('recurringExpenses');

  @override
  Future<Either<Failure, List<RecurringExpense>>> getRecurringExpenses() async {
    try {
      final snapshot = await _expenses.orderBy('dueAt').get();
      return right(snapshot.docs.map(RecurringExpenseModel.fromDocument).toList());
    } on Object catch (error, stackTrace) {
      AppLogger.error('FirestoreRecurringExpenseRepository: falha ao carregar.', error, stackTrace);
      return left(_failure(error));
    }
  }

  @override
  Future<Either<Failure, RecurringExpense>> saveRecurringExpense(RecurringExpense expense) async {
    if (expense.description.trim().isEmpty || expense.amountCents <= 0) {
      return left(const ValidationFailure(message: 'Informe descrição e valor maior que zero.'));
    }
    if (expense.dueAt.isAfter(DateTime.now().add(const Duration(days: 365 * 10)))) {
      return left(const ValidationFailure(message: 'A data de vencimento está muito distante.'));
    }
    try {
      final ref = expense.id.isEmpty ? _expenses.doc() : _expenses.doc(expense.id);
      final now = DateTime.now();
      final saved = RecurringExpenseModel(
        id: ref.id,
        description: expense.description.trim(),
        amountCents: expense.amountCents,
        category: expense.category.trim(),
        categoryOptionId: expense.categoryOptionId,
        frequency: expense.frequency,
        dueAt: expense.dueAt,
        status: expense.status,
        notify: expense.notify,
        createdAt: expense.id.isEmpty ? now : expense.createdAt,
        updatedAt: now,
        billingDay: expense.billingDay ?? expense.dueAt.day,
        billingMonth: expense.billingMonth ?? expense.dueAt.month,
      );
      await ref.set(saved.toMap());
      return right(saved);
    } on Object catch (error, stackTrace) {
      AppLogger.error('FirestoreRecurringExpenseRepository: falha ao salvar.', error, stackTrace);
      return left(_failure(error));
    }
  }

  @override
  Future<Either<Failure, Unit>> setStatus(String id, RecurringExpenseStatus status) async {
    try {
      await _expenses.doc(id).update({'status': status.name, 'updatedAt': Timestamp.now()});
      return right(unit);
    } on Object catch (error, stackTrace) {
      AppLogger.error('FirestoreRecurringExpenseRepository: falha ao atualizar estado.', error, stackTrace);
      return left(_failure(error));
    }
  }

  @override
  Future<Either<Failure, DriverActivity>> confirmPayment({
    required RecurringExpense expense,
    required DateTime dueAt,
    required DateTime paidAt,
    required String note,
  }) async {
    try {
      final user = _userDocument();
      final recurrenceRef = _expenses.doc(expense.id);
      final key = _occurrenceKey(dueAt);
      final activityId = 'rec-${expense.id}-$key';
      final activityRef = user.collection('activities').doc(activityId);
      final occurrenceRef = recurrenceRef.collection('occurrences').doc(key);

      final activity = await _firestore.runTransaction<DriverActivity>((transaction) async {
        final recurrenceSnapshot = await transaction.get(recurrenceRef);
        final activitySnapshot = await transaction.get(activityRef);
        if (activitySnapshot.exists) {
          return DriverActivityModel.fromDocument(activitySnapshot);
        }
        if (!recurrenceSnapshot.exists) throw const NotFoundException('Despesa recorrente não encontrada.');
        final current = RecurringExpenseModel.fromDocument(recurrenceSnapshot);
        if (current.status != RecurringExpenseStatus.active) {
          throw const ValidationException('Ative a recorrência antes de confirmar o pagamento.');
        }
        if (!_sameDate(current.dueAt, dueAt)) {
          throw const ValidationException('Esta ocorrência já foi avançada. Atualize a lista.');
        }
        final paid = DriverActivityModel(
          id: activityId,
          kind: ActivityKind.expense,
          title: current.description,
          category: current.category,
          occurredAt: paidAt,
          amountCents: current.amountCents,
          note: note.trim(),
          optionId: current.categoryOptionId,
          recurringExpenseId: current.id,
          recurrenceOccurrenceKey: key,
        );
        final nextDue = nextOccurrence(
          current.dueAt,
          current.frequency,
          billingDay: current.billingDay,
          billingMonth: current.billingMonth,
        );
        transaction.set(activityRef, paid.toMap());
        transaction.set(occurrenceRef, {
          'dueAt': Timestamp.fromDate(dueAt),
          'paidAt': Timestamp.fromDate(paidAt),
          'activityId': activityId,
          'amountCents': current.amountCents,
          'category': current.category,
        });
        transaction.update(recurrenceRef, {
          'dueAt': Timestamp.fromDate(nextDue),
          'updatedAt': Timestamp.now(),
        });
        return paid;
      });
      return right(activity);
    } on Object catch (error, stackTrace) {
      AppLogger.error('FirestoreRecurringExpenseRepository: falha ao confirmar pagamento.', error, stackTrace);
      return left(_failure(error));
    }
  }

  @override
  Future<Either<Failure, Unit>> skipOccurrence({
    required RecurringExpense expense,
    required DateTime dueAt,
  }) async {
    try {
      final ref = _expenses.doc(expense.id);
      final key = _occurrenceKey(dueAt);
      await _firestore.runTransaction<void>((transaction) async {
        final snapshot = await transaction.get(ref);
        if (!snapshot.exists) throw const NotFoundException('Despesa recorrente não encontrada.');
        final current = RecurringExpenseModel.fromDocument(snapshot);
        if (snapshot.data()?['lastSkippedKey'] == key) return;
        if (current.status != RecurringExpenseStatus.active || !_sameDate(current.dueAt, dueAt)) {
          throw const ValidationException('Esta ocorrência não pode ser ignorada. Atualize a lista.');
        }
        final nextDue = nextOccurrence(
          current.dueAt,
          current.frequency,
          billingDay: current.billingDay,
          billingMonth: current.billingMonth,
        );
        transaction.update(ref, {
          'dueAt': Timestamp.fromDate(nextDue),
          'lastSkippedKey': key,
          'updatedAt': Timestamp.now(),
        });
      });
      return right(unit);
    } on Object catch (error, stackTrace) {
      AppLogger.error('FirestoreRecurringExpenseRepository: falha ao ignorar ocorrência.', error, stackTrace);
      return left(_failure(error));
    }
  }

  String _occurrenceKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  bool _sameDate(DateTime first, DateTime second) =>
      first.year == second.year && first.month == second.month && first.day == second.day;

  Failure _failure(Object error) {
    if (error is StateError) return const AuthFailure(message: 'Faça login para acessar despesas recorrentes.');
    if (error is NotFoundException) return NotFoundFailure(message: error.message);
    if (error is ValidationException) return ValidationFailure(message: error.message);
    if (error is FirebaseException) return const ServerFailure(message: 'Não foi possível salvar a despesa recorrente. Tente novamente.');
    return const UnknownFailure(message: 'Não foi possível concluir a operação.');
  }
}

class NotFoundException implements Exception {
  const NotFoundException(this.message);
  final String message;
}

class ValidationException implements Exception {
  const ValidationException(this.message);
  final String message;
}

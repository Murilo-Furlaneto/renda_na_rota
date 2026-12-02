import 'package:fpdart/fpdart.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/recurring_expenses/domain/recurring_expense.dart';

abstract interface class RecurringExpenseRepository {
  Future<Either<Failure, List<RecurringExpense>>> getRecurringExpenses();
  Future<Either<Failure, RecurringExpense>> saveRecurringExpense(RecurringExpense expense);
  Future<Either<Failure, Unit>> setStatus(String id, RecurringExpenseStatus status);
  Future<Either<Failure, DriverActivity>> confirmPayment({
    required RecurringExpense expense,
    required DateTime dueAt,
    required DateTime paidAt,
    required String note,
  });
  Future<Either<Failure, Unit>> skipOccurrence({
    required RecurringExpense expense,
    required DateTime dueAt,
  });
}

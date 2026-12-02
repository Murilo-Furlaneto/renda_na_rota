import 'package:equatable/equatable.dart';

enum RecurrenceFrequency { weekly, monthly, yearly }
enum RecurringExpenseStatus { active, paused, archived }

DateTime nextOccurrence(
  DateTime dueAt,
  RecurrenceFrequency frequency, {
  int? billingDay,
  int? billingMonth,
}) {
  switch (frequency) {
    case RecurrenceFrequency.weekly:
      return dueAt.add(const Duration(days: 7));
    case RecurrenceFrequency.monthly:
      final nextMonth = DateTime(dueAt.year, dueAt.month + 1);
      final day = (billingDay ?? dueAt.day).clamp(1, DateTime(nextMonth.year, nextMonth.month + 1, 0).day);
      return DateTime(nextMonth.year, nextMonth.month, day, dueAt.hour, dueAt.minute);
    case RecurrenceFrequency.yearly:
      final nextYear = dueAt.year + 1;
      final month = billingMonth ?? dueAt.month;
      final day = (billingDay ?? dueAt.day).clamp(1, DateTime(nextYear, month + 1, 0).day);
      return DateTime(nextYear, month, day, dueAt.hour, dueAt.minute);
  }
}

class RecurringExpense extends Equatable {
  const RecurringExpense({
    required this.id,
    required this.description,
    required this.amountCents,
    required this.category,
    required this.frequency,
    required this.dueAt,
    required this.status,
    required this.notify,
    required this.createdAt,
    required this.updatedAt,
    this.categoryOptionId,
    this.billingDay,
    this.billingMonth,
  });

  final String id;
  final String description;
  final int amountCents;
  final String category;
  final String? categoryOptionId;
  final RecurrenceFrequency frequency;
  final DateTime dueAt;
  final RecurringExpenseStatus status;
  final bool notify;
  final int? billingDay;
  final int? billingMonth;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
    id,
    description,
    amountCents,
    category,
    categoryOptionId,
    frequency,
    dueAt,
    status,
    notify,
    billingDay,
    billingMonth,
    createdAt,
    updatedAt,
  ];
}

class RecurringExpenseOccurrence extends Equatable {
  const RecurringExpenseOccurrence({
    required this.dueAt,
    required this.expense,
    required this.isPaid,
  });

  final DateTime dueAt;
  final RecurringExpense expense;
  final bool isPaid;

  String get key => '${dueAt.year.toString().padLeft(4, '0')}-${dueAt.month.toString().padLeft(2, '0')}-${dueAt.day.toString().padLeft(2, '0')}';

  @override
  List<Object> get props => [dueAt, expense, isPaid];
}

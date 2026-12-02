import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:renda_na_rota/features/recurring_expenses/domain/recurring_expense.dart';

class RecurringExpenseModel extends RecurringExpense {
  const RecurringExpenseModel({
    required super.id,
    required super.description,
    required super.amountCents,
    required super.category,
    required super.frequency,
    required super.dueAt,
    required super.status,
    required super.notify,
    required super.createdAt,
    required super.updatedAt,
    super.categoryOptionId,
    super.billingDay,
    super.billingMonth,
  });

  factory RecurringExpenseModel.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    if (data == null) throw FormatException('Recorrência sem conteúdo.');
    final frequencyName = data['frequency'] as String?;
    final statusName = data['status'] as String? ?? 'active';
    final dueAt = data['dueAt'];
    final createdAt = data['createdAt'];
    final updatedAt = data['updatedAt'];
    if (dueAt is! Timestamp || createdAt is! Timestamp || updatedAt is! Timestamp) {
      throw const FormatException('Datas da recorrência inválidas.');
    }
    return RecurringExpenseModel(
      id: document.id,
      description: data['description'] as String,
      amountCents: data['amountCents'] as int,
      category: data['category'] as String,
      categoryOptionId: data['categoryOptionId'] as String?,
      frequency: RecurrenceFrequency.values.firstWhere(
        (value) => value.name == frequencyName,
        orElse: () => throw const FormatException('Frequência inválida.'),
      ),
      dueAt: dueAt.toDate().toLocal(),
      status: RecurringExpenseStatus.values.firstWhere(
        (value) => value.name == statusName,
        orElse: () => throw const FormatException('Estado da recorrência inválido.'),
      ),
      notify: data['notify'] as bool? ?? true,
      billingDay: data['billingDay'] as int? ?? dueAt.toDate().day,
      billingMonth: data['billingMonth'] as int? ?? dueAt.toDate().month,
      createdAt: createdAt.toDate().toLocal(),
      updatedAt: updatedAt.toDate().toLocal(),
    );
  }

  Map<String, Object?> toMap() => {
    'description': description,
    'amountCents': amountCents,
    'category': category,
    'categoryOptionId': categoryOptionId,
    'frequency': frequency.name,
    'dueAt': Timestamp.fromDate(dueAt),
    'status': status.name,
    'notify': notify,
    'billingDay': billingDay ?? dueAt.day,
    'billingMonth': billingMonth ?? dueAt.month,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': Timestamp.fromDate(updatedAt),
  };
}

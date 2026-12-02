import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';

class DriverActivityModel extends DriverActivity {
  const DriverActivityModel({
    required super.id,
    required super.kind,
    required super.title,
    required super.category,
    required super.occurredAt,
    required super.amountCents,
    super.platformFeeCents,
    super.fuelCostCents,
    super.fuelCostPerKmCents,
    super.distanceKm,
    super.durationMinutes,
    super.origin,
    super.destination,
    super.note,
    super.optionId,
    super.vehicleId,
    super.vehicleNameSnapshot,
    super.recurringExpenseId,
    super.recurrenceOccurrenceKey,
  });

  factory DriverActivityModel.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    if (data == null) {
      throw FormatException('Lançamento sem conteúdo: ${document.id}');
    }
    final kindValue = data['kind'];
    if (kindValue != ActivityKind.trip.name &&
        kindValue != ActivityKind.expense.name) {
      throw FormatException('Tipo de lançamento inválido: ${document.id}');
    }
    final occurredAt = data['occurredAt'];
    if (occurredAt is! Timestamp) {
      throw FormatException('Data de lançamento inválida: ${document.id}');
    }
    final distanceKm = (data['distanceKm'] as num?)?.toDouble() ?? 0;
    final fuelCostCents = data['fuelCostCents'] as int? ?? 0;
    final storedFuelCostPerKmCents = data['fuelCostPerKmCents'] as int?;
    final fuelCostPerKmCents =
        storedFuelCostPerKmCents ??
        (distanceKm > 0 && fuelCostCents > 0
            ? (fuelCostCents / distanceKm).round()
            : 50);
    return DriverActivityModel(
      id: document.id,
      kind: kindValue == ActivityKind.trip.name
          ? ActivityKind.trip
          : ActivityKind.expense,
      title: data['title'] as String,
      category: data['category'] as String,
      occurredAt: occurredAt.toDate().toLocal(),
      amountCents: data['amountCents'] as int,
      platformFeeCents: data['platformFeeCents'] as int? ?? 0,
      fuelCostCents: fuelCostCents,
      fuelCostPerKmCents: fuelCostPerKmCents,
      distanceKm: distanceKm,
      durationMinutes: data['durationMinutes'] as int? ?? 0,
      origin: data['origin'] as String? ?? '',
      destination: data['destination'] as String? ?? '',
      note: data['note'] as String? ?? '',
      optionId: data['optionId'] as String?,
      vehicleId: data['vehicleId'] as String?,
      vehicleNameSnapshot: data['vehicleNameSnapshot'] as String?,
      recurringExpenseId: data['recurringExpenseId'] as String?,
      recurrenceOccurrenceKey: data['recurrenceOccurrenceKey'] as String?,
    );
  }

  Map<String, Object?> toMap() => {
    'kind': kind.name,
    'title': title,
    'category': category,
    'occurredAt': Timestamp.fromDate(occurredAt),
    'amountCents': amountCents,
    'platformFeeCents': platformFeeCents,
    'fuelCostCents': fuelCostCents,
    'fuelCostPerKmCents': fuelCostPerKmCents,
    'distanceKm': distanceKm,
    'durationMinutes': durationMinutes,
    'origin': origin,
    'destination': destination,
    'note': note,
    if (optionId != null) 'optionId': optionId,
    if (vehicleId != null) 'vehicleId': vehicleId,
    if (vehicleNameSnapshot != null) 'vehicleNameSnapshot': vehicleNameSnapshot,
    if (recurringExpenseId != null) 'recurringExpenseId': recurringExpenseId,
    if (recurrenceOccurrenceKey != null)
      'recurrenceOccurrenceKey': recurrenceOccurrenceKey,
  };
}

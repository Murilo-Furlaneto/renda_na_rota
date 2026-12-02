import 'package:equatable/equatable.dart';

enum ActivityKind { trip, expense }

class DriverActivity extends Equatable {
  const DriverActivity({
    required this.id,
    required this.kind,
    required this.title,
    required this.category,
    required this.occurredAt,
    required this.amountCents,
    this.platformFeeCents = 0,
    this.fuelCostCents = 0,
    this.fuelCostPerKmCents = 50,
    this.distanceKm = 0,
    this.durationMinutes = 0,
    this.origin = '',
    this.destination = '',
    this.note = '',
    this.optionId,
    this.vehicleId,
    this.vehicleNameSnapshot,
    this.recurringExpenseId,
    this.recurrenceOccurrenceKey,
  });

  final String id;
  final ActivityKind kind;
  final String title;
  final String category;
  final DateTime occurredAt;
  final int amountCents;
  final int platformFeeCents;
  final int fuelCostCents;
  final int fuelCostPerKmCents;
  final double distanceKm;
  final int durationMinutes;
  final String origin;
  final String destination;
  final String note;
  final String? optionId;
  final String? vehicleId;
  final String? vehicleNameSnapshot;
  final String? recurringExpenseId;
  final String? recurrenceOccurrenceKey;

  int get netCents => kind == ActivityKind.trip
      ? amountCents - platformFeeCents - fuelCostCents
      : -amountCents;

  int get receivedCents =>
      kind == ActivityKind.trip ? amountCents - platformFeeCents : 0;

  @override
  List<Object?> get props => [
    id,
    kind,
    title,
    category,
    occurredAt,
    amountCents,
    platformFeeCents,
    fuelCostCents,
    fuelCostPerKmCents,
    distanceKm,
    durationMinutes,
    origin,
    destination,
    note,
    optionId,
    vehicleId,
    vehicleNameSnapshot,
    recurringExpenseId,
    recurrenceOccurrenceKey,
  ];
}

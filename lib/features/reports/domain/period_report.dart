import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';

enum ReportKind { all, trips, expenses }

class ReportFilters {
  const ReportFilters({
    required this.start,
    required this.end,
    this.kind = ReportKind.all,
    this.category,
    this.vehicleId,
  });

  final DateTime start;
  final DateTime end;
  final ReportKind kind;
  final String? category;
  /// `null` means all vehicles, empty string means activities without vehicle.
  final String? vehicleId;

  DateTime get endExclusive => DateTime(end.year, end.month, end.day + 1);
  int get dayCount => DateTime(end.year, end.month, end.day)
      .difference(DateTime(start.year, start.month, start.day)).inDays + 1;

  String? get validationError {
    final first = DateTime(start.year, start.month, start.day);
    final last = DateTime(end.year, end.month, end.day);
    if (first.isAfter(last)) return 'A data inicial deve ser anterior à final.';
    final today = DateTime.now();
    if (last.isAfter(DateTime(today.year, today.month, today.day))) return 'O período não pode incluir datas futuras.';
    if (dayCount > 366) return 'O intervalo máximo é de 366 dias.';
    return null;
  }
}

class ReportDay {
  const ReportDay({required this.date, required this.netCents, required this.tripCount, required this.expenseCount});
  final DateTime date;
  final int netCents;
  final int tripCount;
  final int expenseCount;
}

class PeriodReport {
  const PeriodReport({required this.activities, required this.days});
  final List<DriverActivity> activities;
  final List<ReportDay> days;

  int get grossCents => activities.where((a) => a.kind == ActivityKind.trip).fold(0, (sum, a) => sum + a.amountCents);
  int get platformFeeCents => activities.where((a) => a.kind == ActivityKind.trip).fold(0, (sum, a) => sum + a.platformFeeCents);
  int get fuelCostCents => activities.where((a) => a.kind == ActivityKind.trip).fold(0, (sum, a) => sum + a.fuelCostCents);
  int get expensesCents => activities.where((a) => a.kind == ActivityKind.expense).fold(0, (sum, a) => sum + a.amountCents);
  int get netCents => activities.fold(0, (sum, a) => sum + a.netCents);
  int get tripCount => activities.where((a) => a.kind == ActivityKind.trip).length;
  double get distanceKm => activities.where((a) => a.kind == ActivityKind.trip).fold(0.0, (sum, a) => sum + a.distanceKm);
  int get durationMinutes => activities.where((a) => a.kind == ActivityKind.trip).fold(0, (sum, a) => sum + a.durationMinutes);
}

PeriodReport calculatePeriodReport({
  required List<DriverActivity> activities,
  required ReportFilters filters,
}) {
  final error = filters.validationError;
  if (error != null) throw ArgumentError(error);
  final start = DateTime(filters.start.year, filters.start.month, filters.start.day);
  final endExclusive = filters.endExclusive;
  final filtered = activities.where((activity) {
    final occurredAt = activity.occurredAt.toLocal();
    if (occurredAt.isBefore(start) || !occurredAt.isBefore(endExclusive)) return false;
    if (filters.kind == ReportKind.trips && activity.kind != ActivityKind.trip) return false;
    if (filters.kind == ReportKind.expenses && activity.kind != ActivityKind.expense) return false;
    if (filters.category != null && filters.category!.isNotEmpty && activity.category != filters.category) return false;
    if (filters.vehicleId != null) {
      if (filters.vehicleId!.isEmpty && activity.vehicleId != null) return false;
      if (filters.vehicleId!.isNotEmpty && activity.vehicleId != filters.vehicleId) return false;
    }
    return true;
  }).toList(growable: false);

  final byDay = <DateTime, List<DriverActivity>>{};
  for (final activity in filtered) {
    final date = DateTime(activity.occurredAt.year, activity.occurredAt.month, activity.occurredAt.day);
    byDay.putIfAbsent(date, () => []).add(activity);
  }
  final days = <ReportDay>[];
  for (var i = 0; i < filters.dayCount; i++) {
    final date = start.add(Duration(days: i));
    final records = byDay[date] ?? const <DriverActivity>[];
    days.add(ReportDay(
      date: date,
      netCents: records.fold(0, (sum, activity) => sum + activity.netCents),
      tripCount: records.where((activity) => activity.kind == ActivityKind.trip).length,
      expenseCount: records.where((activity) => activity.kind == ActivityKind.expense).length,
    ));
  }
  return PeriodReport(activities: filtered, days: days);
}

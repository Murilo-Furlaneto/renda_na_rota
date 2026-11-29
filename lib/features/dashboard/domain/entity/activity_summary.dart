import 'package:renda_na_rota/features/dashboard/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/dashboard/domain/enum/dashboard_period.dart';

class ActivitySummary {
  const ActivitySummary({
    required this.activities,
    required this.grossCents,
    required this.expenseCents,
    required this.netCents,
    required this.tripCount,
    required this.distanceKm,
    required this.durationMinutes,
  });

  factory ActivitySummary.fromActivities(
    List<DriverActivity> activities,
    DashboardPeriod period, {
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final start = switch (period) {
      DashboardPeriod.today => DateTime(today.year, today.month, today.day),
      DashboardPeriod.week => DateTime(
        today.year,
        today.month,
        today.day - (today.weekday - 1),
      ),
      DashboardPeriod.month => DateTime(today.year, today.month),
    };
    final filtered = activities
        .where(
          (activity) =>
              !activity.occurredAt.isBefore(start) &&
              !activity.occurredAt.isAfter(today),
        )
        .toList(growable: false);
    final trips = filtered
        .where((activity) => activity.kind == ActivityKind.trip)
        .toList(growable: false);
    final expenses = filtered.where(
      (activity) => activity.kind == ActivityKind.expense,
    );

    return ActivitySummary(
      activities: filtered,
      grossCents: trips.fold(
        0,
        (total, activity) => total + activity.amountCents,
      ),
      expenseCents: expenses.fold(
        0,
        (total, activity) => total + activity.amountCents,
      ),
      netCents: filtered.fold(
        0,
        (total, activity) => total + activity.netCents,
      ),
      tripCount: trips.length,
      distanceKm: trips.fold(
        0,
        (total, activity) => total + activity.distanceKm,
      ),
      durationMinutes: trips.fold(
        0,
        (total, activity) => total + activity.durationMinutes,
      ),
    );
  }

  final List<DriverActivity> activities;
  final int grossCents;
  final int expenseCents;
  final int netCents;
  final int tripCount;
  final double distanceKm;
  final int durationMinutes;

  double get netPerHour =>
      durationMinutes == 0 ? 0 : netCents * 60 / durationMinutes;

  double get netPerKm => distanceKm == 0 ? 0 : netCents / distanceKm;
}

import 'package:flutter/material.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/activities/presentation/components/activity_formatters.dart';

class ActivityTile extends StatelessWidget {
  const ActivityTile({required this.activity, required this.onTap, super.key});

  final DriverActivity activity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isTrip = activity.kind == ActivityKind.trip;
    final amount = activity.netCents;
    final amountColor = amount < 0
        ? const Color(0xFFC62828)
        : const Color(0xFF006C4C);
    final timeDescription = [
      formatActivityTime(activity.occurredAt),
      if (activity.distanceKm > 0)
        '${activity.distanceKm.toStringAsFixed(1)} km',
      if (activity.durationMinutes > 0) '${activity.durationMinutes} min',
    ].join(' • ');

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE3EDE6)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: isTrip
                    ? const Color(0xFFE8F5E9)
                    : const Color(0xFFFFEBEE),
                child: Icon(
                  isTrip
                      ? Icons.directions_car_filled_rounded
                      : Icons.receipt_long_rounded,
                  color: isTrip
                      ? const Color(0xFF2E7D32)
                      : const Color(0xFFD32F2F),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: Color(0xFF191C1A),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        activity.category,
                        if (timeDescription.isNotEmpty) timeDescription,
                      ].join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF707973),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${amount < 0 ? '−' : '+'} ${formatCurrencyCents(amount.abs())}',
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: amountColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

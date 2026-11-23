import 'package:flutter/material.dart';

@immutable
class DriverMetricsColors extends ThemeExtension<DriverMetricsColors> {
  final Color income;
  final Color expense;
  final Color fuel;
  final Color maintenance;
  final Color cardBackground;

  const DriverMetricsColors({
    required this.income,
    required this.expense,
    required this.fuel,
    required this.maintenance,
    required this.cardBackground,
  });

  @override
  DriverMetricsColors copyWith({
    Color? income,
    Color? expense,
    Color? fuel,
    Color? maintenance,
    Color? cardBackground,
  }) {
    return DriverMetricsColors(
      income: income ?? this.income,
      expense: expense ?? this.expense,
      fuel: fuel ?? this.fuel,
      maintenance: maintenance ?? this.maintenance,
      cardBackground: cardBackground ?? this.cardBackground,
    );
  }

  @override
  DriverMetricsColors lerp(ThemeExtension<DriverMetricsColors>? other, double t) {
    if (other is! DriverMetricsColors) return this;
    return DriverMetricsColors(
      income: Color.lerp(income, other.income, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      fuel: Color.lerp(fuel, other.fuel, t)!,
      maintenance: Color.lerp(maintenance, other.maintenance, t)!,
      cardBackground: Color.lerp(cardBackground, other.cardBackground, t)!,
    );
  }
}
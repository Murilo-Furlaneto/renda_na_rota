import 'package:equatable/equatable.dart';

const defaultFuelCostPerKmCents = 50;
const maxActiveVehicles = 10;

class DriverVehicle extends Equatable {
  const DriverVehicle({
    required this.id,
    required this.name,
    required this.fuelCostPerKmCents,
    required this.isArchived,
    required this.createdAt,
    required this.updatedAt,
    this.make = '',
    this.model = '',
    this.year,
    this.note = '',
  });

  final String id;
  final String name;
  final String make;
  final String model;
  final int? year;
  final int fuelCostPerKmCents;
  final String note;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  static String? validateName(String value) {
    if (value.trim().isEmpty) return 'Informe um nome para o veículo.';
    if (value.trim().length > 40) return 'Use no máximo 40 caracteres.';
    return null;
  }

  @override
  List<Object?> get props => [
    id,
    name,
    make,
    model,
    year,
    fuelCostPerKmCents,
    note,
    isArchived,
    createdAt,
    updatedAt,
  ];
}

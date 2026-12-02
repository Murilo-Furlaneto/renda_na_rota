import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:renda_na_rota/features/vehicles/domain/driver_vehicle.dart';

class DriverVehicleModel extends DriverVehicle {
  const DriverVehicleModel({
    required super.id,
    required super.name,
    required super.fuelCostPerKmCents,
    required super.isArchived,
    required super.createdAt,
    required super.updatedAt,
    super.make,
    super.model,
    super.year,
    super.note,
  });

  factory DriverVehicleModel.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    if (data == null) throw FormatException('Veículo sem conteúdo.');
    final createdAt = data['createdAt'];
    final updatedAt = data['updatedAt'];
    if (createdAt is! Timestamp || updatedAt is! Timestamp) {
      throw const FormatException('Datas do veículo inválidas.');
    }
    return DriverVehicleModel(
      id: document.id,
      name: data['name'] as String,
      make: data['make'] as String? ?? '',
      model: data['model'] as String? ?? '',
      year: data['year'] as int?,
      fuelCostPerKmCents: data['fuelCostPerKmCents'] as int? ?? 50,
      note: data['note'] as String? ?? '',
      isArchived: data['isArchived'] as bool? ?? false,
      createdAt: createdAt.toDate().toLocal(),
      updatedAt: updatedAt.toDate().toLocal(),
    );
  }

  Map<String, Object?> toMap() => {
    'name': name,
    'make': make,
    'model': model,
    'year': year,
    'fuelCostPerKmCents': fuelCostPerKmCents,
    'note': note,
    'isArchived': isArchived,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': Timestamp.fromDate(updatedAt),
  };
}

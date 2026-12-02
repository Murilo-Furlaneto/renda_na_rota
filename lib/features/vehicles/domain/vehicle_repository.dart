import 'package:fpdart/fpdart.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/features/vehicles/domain/driver_vehicle.dart';

abstract interface class VehicleRepository {
  Future<Either<Failure, List<DriverVehicle>>> getVehicles();
  Future<Either<Failure, DriverVehicle>> saveVehicle(DriverVehicle vehicle);
  Future<Either<Failure, Unit>> archiveVehicle(String id);
}

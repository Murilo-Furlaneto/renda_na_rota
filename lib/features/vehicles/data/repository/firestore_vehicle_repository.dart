import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/core/log/app_logger.dart';
import 'package:renda_na_rota/features/vehicles/data/model/driver_vehicle_model.dart';
import 'package:renda_na_rota/features/vehicles/domain/driver_vehicle.dart';
import 'package:renda_na_rota/features/vehicles/domain/vehicle_repository.dart';

class FirestoreVehicleRepository implements VehicleRepository {
  FirestoreVehicleRepository(this._firestore, this._auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _vehicles {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Faça login para acessar seus veículos.');
    return _firestore.collection('users').doc(user.uid).collection('vehicles');
  }

  @override
  Future<Either<Failure, List<DriverVehicle>>> getVehicles() async {
    try {
      final snapshot = await _vehicles.get();
      return right(snapshot.docs.map(DriverVehicleModel.fromDocument).toList());
    } on Object catch (error, stackTrace) {
      AppLogger.error('FirestoreVehicleRepository: falha ao carregar veículos.', error, stackTrace);
      return left(_failure(error));
    }
  }

  @override
  Future<Either<Failure, DriverVehicle>> saveVehicle(DriverVehicle vehicle) async {
    if (DriverVehicle.validateName(vehicle.name) != null || vehicle.fuelCostPerKmCents < 0) {
      return left(const ValidationFailure(message: 'Informe dados válidos para o veículo.'));
    }
    try {
      final docs = (await _vehicles.get()).docs;
      if (vehicle.id.isEmpty && docs.where((doc) => doc.data()['isArchived'] != true).length >= maxActiveVehicles) {
        return left(const ValidationFailure(message: 'É permitido ter até 10 veículos ativos.'));
      }
      final ref = vehicle.id.isEmpty ? _vehicles.doc() : _vehicles.doc(vehicle.id);
      final now = DateTime.now();
      final saved = DriverVehicleModel(
        id: ref.id,
        name: vehicle.name.trim(),
        make: vehicle.make.trim(),
        model: vehicle.model.trim(),
        year: vehicle.year,
        fuelCostPerKmCents: vehicle.fuelCostPerKmCents,
        note: vehicle.note.trim(),
        isArchived: vehicle.isArchived,
        createdAt: vehicle.id.isEmpty ? now : vehicle.createdAt,
        updatedAt: now,
      );
      await ref.set(saved.toMap());
      return right(saved);
    } on Object catch (error, stackTrace) {
      AppLogger.error('FirestoreVehicleRepository: falha ao salvar veículo.', error, stackTrace);
      return left(_failure(error));
    }
  }

  @override
  Future<Either<Failure, Unit>> archiveVehicle(String id) async {
    try {
      await _vehicles.doc(id).update({'isArchived': true, 'updatedAt': Timestamp.now()});
      return right(unit);
    } on Object catch (error, stackTrace) {
      AppLogger.error('FirestoreVehicleRepository: falha ao arquivar veículo.', error, stackTrace);
      return left(_failure(error));
    }
  }

  Failure _failure(Object error) {
    if (error is StateError) return const AuthFailure(message: 'Faça login para acessar seus veículos.');
    if (error is FirebaseException) return const ServerFailure(message: 'Não foi possível acessar seus veículos.');
    return const UnknownFailure(message: 'Não foi possível concluir a operação.');
  }
}

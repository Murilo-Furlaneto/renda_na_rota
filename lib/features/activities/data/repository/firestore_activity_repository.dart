import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:renda_na_rota/features/activities/data/model/driver_activity_model.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/activities/domain/repository/activity_repository.dart';

class FirestoreActivityRepository implements ActivityRepository {
  FirestoreActivityRepository(this._firestore, this._firebaseAuth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;

  CollectionReference<Map<String, dynamic>> get _activities {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw StateError(
        'É necessário estar autenticado para ver os lançamentos.',
      );
    }
    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('activities');
  }

  @override
  Stream<List<DriverActivity>> watchActivities() => _activities
      .orderBy('occurredAt', descending: true)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map(DriverActivityModel.fromDocument)
            .toList(growable: false),
      );

  @override
  Future<DriverActivity> saveActivity(DriverActivity activity) async {
    final document = activity.id.isEmpty
        ? _activities.doc()
        : _activities.doc(activity.id);
    final model = DriverActivityModel(
      id: document.id,
      kind: activity.kind,
      title: activity.title,
      category: activity.category,
      occurredAt: activity.occurredAt,
      amountCents: activity.amountCents,
      platformFeeCents: activity.platformFeeCents,
      fuelCostCents: activity.fuelCostCents,
      fuelCostPerKmCents: activity.fuelCostPerKmCents,
      distanceKm: activity.distanceKm,
      durationMinutes: activity.durationMinutes,
      origin: activity.origin,
      destination: activity.destination,
      note: activity.note,
    );
    await document.set(model.toMap());
    return model;
  }

  @override
  Future<void> deleteActivity(String activityId) =>
      _activities.doc(activityId).delete();
}

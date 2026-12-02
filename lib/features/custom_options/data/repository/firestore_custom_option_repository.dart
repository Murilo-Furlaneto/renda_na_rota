import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/core/log/app_logger.dart';
import 'package:renda_na_rota/features/custom_options/data/model/custom_option_model.dart';
import 'package:renda_na_rota/features/custom_options/domain/custom_option.dart';
import 'package:renda_na_rota/features/custom_options/domain/custom_option_repository.dart';

class FirestoreCustomOptionRepository implements CustomOptionRepository {
  FirestoreCustomOptionRepository(this._firestore, this._auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> _collection(CustomOptionType type) {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Faça login para acessar suas opções.');
    final collection = type == CustomOptionType.platform ? 'platforms' : 'expenseCategories';
    return _firestore.collection('users').doc(user.uid).collection(collection);
  }

  @override
  Future<Either<Failure, List<CustomOption>>> getOptions() async {
    try {
      final options = <CustomOption>[];
      for (final type in CustomOptionType.values) {
        final snapshot = await _collection(type).get();
        options.addAll(snapshot.docs.map((doc) => CustomOptionModel.fromDocument(doc, type)));
      }
      return right(options);
    } on Object catch (error, stackTrace) {
      AppLogger.error('FirestoreCustomOptionRepository: falha ao carregar opções.', error, stackTrace);
      return left(_failure(error));
    }
  }

  @override
  Future<Either<Failure, CustomOption>> saveOption({
    required CustomOptionType type,
    required String name,
    String? id,
  }) async {
    final message = CustomOption.validateName(name);
    if (message != null) return left(ValidationFailure(message: message));
    final normalized = CustomOption.normalize(name);
    try {
      final collection = _collection(type);
      final snapshot = await collection.get();
      final docs = snapshot.docs;
      final duplicate = docs.any((doc) =>
          doc.id != id &&
          (doc.data()['normalizedName'] as String? ??
                  CustomOption.normalize(doc.data()['name'] as String? ?? '')) ==
              normalized);
      if (duplicate) return left(const ValidationFailure(message: 'Já existe uma opção com esse nome.'));
      if (id == null && docs.length >= maxCustomOptionsPerType) {
        return left(const ValidationFailure(message: 'Você atingiu o limite de 20 opções personalizadas.'));
      }
      final now = DateTime.now();
      final ref = id == null ? collection.doc() : collection.doc(id);
      Map<String, dynamic>? existing;
      if (id != null) {
        for (final doc in docs) {
          if (doc.id == id) {
            existing = doc.data();
            break;
          }
        }
      }
      final createdAt = existing?['createdAt'] is Timestamp
          ? (existing!['createdAt'] as Timestamp).toDate().toLocal()
          : now;
      final model = CustomOptionModel(
        id: ref.id,
        type: type,
        name: name.trim(),
        normalizedName: normalized,
        isArchived: existing?['isArchived'] as bool? ?? false,
        createdAt: createdAt,
        updatedAt: now,
      );
      await ref.set(model.toMap());
      return right(model);
    } on Object catch (error, stackTrace) {
      AppLogger.error('FirestoreCustomOptionRepository: falha ao salvar opção.', error, stackTrace);
      return left(_failure(error));
    }
  }

  @override
  Future<Either<Failure, Unit>> archiveOption(String id) async {
    try {
      for (final type in CustomOptionType.values) {
        final ref = _collection(type).doc(id);
        final snapshot = await ref.get();
        if (snapshot.exists) {
          await ref.update({'isArchived': true, 'updatedAt': Timestamp.now()});
          return right(unit);
        }
      }
      return left(const ValidationFailure(message: 'Opção não encontrada.'));
    } on Object catch (error, stackTrace) {
      AppLogger.error('FirestoreCustomOptionRepository: falha ao arquivar opção.', error, stackTrace);
      return left(_failure(error));
    }
  }

  Failure _failure(Object error) {
    if (error is StateError) return const AuthFailure(message: 'Faça login para acessar suas opções.');
    if (error is FirebaseException) return const ServerFailure(message: 'Não foi possível acessar suas opções.');
    return const UnknownFailure(message: 'Não foi possível concluir a operação.');
  }
}

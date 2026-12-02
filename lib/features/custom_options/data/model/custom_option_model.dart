import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:renda_na_rota/features/custom_options/domain/custom_option.dart';

class CustomOptionModel extends CustomOption {
  const CustomOptionModel({
    required super.id,
    required super.type,
    required super.name,
    required super.normalizedName,
    required super.isArchived,
    required super.createdAt,
    required super.updatedAt,
  });

  factory CustomOptionModel.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
    CustomOptionType type,
  ) {
    final data = document.data();
    if (data == null) throw FormatException('Opção sem conteúdo.');
    final createdAt = data['createdAt'];
    final updatedAt = data['updatedAt'];
    if (createdAt is! Timestamp || updatedAt is! Timestamp) {
      throw const FormatException('Datas da opção inválidas.');
    }
    return CustomOptionModel(
      id: document.id,
      type: type,
      name: data['name'] as String,
      normalizedName: data['normalizedName'] as String? ??
          CustomOption.normalize(data['name'] as String),
      isArchived: data['isArchived'] as bool? ?? false,
      createdAt: createdAt.toDate().toLocal(),
      updatedAt: updatedAt.toDate().toLocal(),
    );
  }

  Map<String, Object?> toMap() => {
    'name': name,
    'normalizedName': normalizedName,
    'isArchived': isArchived,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': Timestamp.fromDate(updatedAt),
  };
}

import 'package:equatable/equatable.dart';

enum CustomOptionType { platform, expenseCategory }

class CustomOption extends Equatable {
  const CustomOption({
    required this.id,
    required this.type,
    required this.name,
    required this.normalizedName,
    required this.isArchived,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final CustomOptionType type;
  final String name;
  final String normalizedName;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  static String normalize(String value) => value.trim().toLowerCase();

  static String? validateName(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'Informe um nome.';
    if (trimmed.length > 40) return 'Use no máximo 40 caracteres.';
    return null;
  }

  @override
  List<Object> get props => [
    id,
    type,
    name,
    normalizedName,
    isArchived,
    createdAt,
    updatedAt,
  ];
}

const maxCustomOptionsPerType = 20;

const defaultPlatforms = ['Uber', '99', 'Particular'];
const defaultExpenseCategories = [
  'Combustível',
  'Alimentação',
  'Manutenção',
  'Lavagem',
  'Outros',
];

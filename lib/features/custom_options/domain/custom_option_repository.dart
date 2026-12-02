import 'package:fpdart/fpdart.dart';
import 'package:renda_na_rota/core/errors/failure.dart';
import 'package:renda_na_rota/features/custom_options/domain/custom_option.dart';

abstract interface class CustomOptionRepository {
  Future<Either<Failure, List<CustomOption>>> getOptions();
  Future<Either<Failure, CustomOption>> saveOption({
    required CustomOptionType type,
    required String name,
    String? id,
  });
  Future<Either<Failure, Unit>> archiveOption(String id);
}

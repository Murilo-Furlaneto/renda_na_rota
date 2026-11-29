import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  const UserEntity({required this.name, required this.email});

  final String name;
  final String email;

  @override
  List<Object> get props => [name, email];
}

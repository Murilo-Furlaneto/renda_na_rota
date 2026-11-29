import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:renda_na_rota/features/auth/domain/entity/user_entity.dart';

class UserCredentialModel extends UserEntity {
  const UserCredentialModel({required super.name, required super.email});

  Map<String, dynamic> toMap() {
    return {'name': name, 'email': email};
  }

  factory UserCredentialModel.fromMap(Map<String, dynamic> map) {
    return UserCredentialModel(
      name: map['name'] ?? '',
      email: map['email'] ?? '',
    );
  }

  String toJson() => json.encode(toMap());

  factory UserCredentialModel.fromJson(String source) =>
      UserCredentialModel.fromMap(json.decode(source));

  factory UserCredentialModel.fromUserFirebase(UserCredential firebaseUser) {
    final user = firebaseUser.user;
    return user == null
        ? const UserCredentialModel(name: '', email: 'Sem email cadastrado')
        : UserCredentialModel.fromFirebaseUser(user);
  }

  factory UserCredentialModel.fromFirebaseUser(User firebaseUser) =>
      UserCredentialModel(
        name: firebaseUser.displayName ?? '',
        email: firebaseUser.email ?? 'Sem email cadastrado',
      );
}

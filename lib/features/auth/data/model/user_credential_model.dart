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
    return UserCredentialModel(
      name: firebaseUser.user?.displayName ?? '',
      email: firebaseUser.user?.email ?? 'Sem email cadastrado',
    );
  }
}

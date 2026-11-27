import 'package:firebase_auth/firebase_auth.dart';

extension FirebaseAuthExceptionMessage on FirebaseAuthException {
  String get passwordResetUserMessage => switch (code) {
    'user-not-found' => 'Não foi possível enviar as instruções. Verifique o e-mail e tente novamente.',
    _ => userMessage,
  };

  String get userMessage => switch (code) {
    'invalid-email' => 'Formato de e-mail inválido.',
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'E-mail ou senha incorretos.',
    'user-disabled' => 'Esta conta foi desativada.',
    'email-already-in-use' => 'Este e-mail já está cadastrado.',
    'weak-password' => 'A senha não atende à política de segurança.',
    'operation-not-allowed' =>
      'Este método de autenticação não está habilitado.',
    'too-many-requests' =>
      'Muitas tentativas. Aguarde um pouco e tente novamente.',
    'network-request-failed' =>
      'Falha de conexão. Verifique sua internet e tente novamente.',
    'account-exists-with-different-credential' =>
      'Este e-mail já está vinculado a outro método de login.',
    'requires-recent-login' =>
      'Entre novamente antes de realizar esta operação.',
    'credential-already-in-use' =>
      'Esta credencial já está vinculada a outra conta.',
    _ => 'Não foi possível concluir a autenticação. Tente novamente.',
  };
}

class AuthValidators {
  AuthValidators._();

  static final _emailPattern = RegExp(
    r'^[^@\s.]+(?:\.[^@\s.]+)*@[^@\s.]+(?:\.[^@\s.]+)+$',
  );
  static final _uppercasePattern = RegExp(r'[A-Z]');
  static final _numberPattern = RegExp(r'[0-9]');
  static final _specialCharacterPattern = RegExp(r'[^A-Za-z0-9]');

  static String? email(
    String? value, {
    String requiredMessage = 'Informe seu e-mail',
  }) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return requiredMessage;
    }
    if (!_emailPattern.hasMatch(email)) {
      return 'E-mail inválido';
    }
    return null;
  }

  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Informe sua senha';
    }
    return null;
  }

  static String? signUpPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Defina uma senha';
    }

    final missingRequirements = <String>[];
    if (value.length < 6) {
      missingRequirements.add('pelo menos 6 caracteres');
    }
    if (!_uppercasePattern.hasMatch(value)) {
      missingRequirements.add('uma letra maiúscula');
    }
    if (!_numberPattern.hasMatch(value)) {
      missingRequirements.add('um número');
    }
    if (!_specialCharacterPattern.hasMatch(value)) {
      missingRequirements.add('um caractere especial');
    }

    if (missingRequirements.isEmpty) {
      return null;
    }

    return 'A senha precisa ter ${missingRequirements.join(', ')}.';
  }
}

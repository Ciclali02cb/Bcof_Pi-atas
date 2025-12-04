import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthValidator {
  static String handleAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email': return 'Correo inválido';
      case 'user-not-found': return 'No existe cuenta con este correo';
      case 'wrong-password': return 'Contraseña incorrecta';
      case 'email-already-in-use': return 'Ya existe una cuenta con este correo';
      case 'weak-password': return 'La contraseña debe tener al menos 6 caracteres';
      default: return 'Error: ${e.message}';
    }
  }

  static Map<String, dynamic> validateLogin(String email, String password) {
    final errors = <String, String>{};

    if (email.isEmpty) {
      errors['email'] = 'Por favor ingresa tu correo';
    } else if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
      errors['email'] = 'Ingresa un correo válido';
    }

    if (password.isEmpty) {
      errors['password'] = 'Por favor ingresa tu contraseña';
    } else if (password.length < 6) {
      errors['password'] = 'La contraseña debe tener al menos 6 caracteres';
    }

    return {
      'isValid': errors.isEmpty,
      'errors': errors,
    };
  }
}

void main() {
  group('AuthValidator - Pruebas Unitarias PURAS', () {

    test('Manejo de errores de Firebase', () {
      expect(
          AuthValidator.handleAuthError(FirebaseAuthException(code: 'user-not-found')),
          'No existe cuenta con este correo'
      );
      expect(
          AuthValidator.handleAuthError(FirebaseAuthException(code: 'wrong-password')),
          'Contraseña incorrecta'
      );
      expect(
          AuthValidator.handleAuthError(FirebaseAuthException(code: 'invalid-email')),
          'Correo inválido'
      );
    });

    test('Validación de formulario de login', () {
      // Caso válido
      final validResult = AuthValidator.validateLogin('test@test.com', 'password123');
      expect(validResult['isValid'], true);
      expect(validResult['errors'], isEmpty);

      // Caso inválido
      final invalidResult = AuthValidator.validateLogin('invalid-email', '123');
      expect(invalidResult['isValid'], false);
      expect(invalidResult['errors']['email'], 'Ingresa un correo válido');
      expect(invalidResult['errors']['password'], 'La contraseña debe tener al menos 6 caracteres');
    });

    test('Escenarios reales para Piñatas La Texana', () {
      // Clientes válidos
      expect(
          AuthValidator.validateLogin('cliente@latexana.com', 'miclave123')['isValid'],
          true
      );

      expect(
          AuthValidator.validateLogin('ventas@texana.com', 'passwordSeguro')['isValid'],
          true
      );

      // Clientes inválidos
      expect(
          AuthValidator.validateLogin('correo-malo', '123')['isValid'],
          false
      );
    });
  });
}
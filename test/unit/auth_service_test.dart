import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:bcof_pinatas/services/auth_service.dart';

// Genera los mocks automáticamente
@GenerateMocks([FirebaseAuth, User, UserCredential])
import 'auth_service_test.mocks.dart';

void main() {
  group('AuthService - Pruebas de Manejo de Errores (SIN Firebase)', () {

    test('handleAuthError - user-not-found retorna mensaje correcto', () {
      final authService = TestableAuthService();
      final exception = FirebaseAuthException(
        code: 'user-not-found',
        message: 'No user found for that email.',
      );
      final errorMessage = authService.handleAuthError(exception);
      expect(errorMessage, 'No existe cuenta con este correo');
    });

    test('handleAuthError - wrong-password retorna mensaje correcto', () {
      final authService = TestableAuthService();
      final exception = FirebaseAuthException(
        code: 'wrong-password',
        message: 'Wrong password provided.',
      );

      final errorMessage = authService.handleAuthError(exception);
      expect(errorMessage, 'Contraseña incorrecta');
    });

    test('handleAuthError - invalid-email retorna mensaje correcto', () {
      final authService = TestableAuthService();
      final exception = FirebaseAuthException(
        code: 'invalid-email',
        message: 'The email address is badly formatted.',
      );

      final errorMessage = authService.handleAuthError(exception);
      expect(errorMessage, 'Correo inválido');
    });

    test('handleAuthError - email-already-in-use retorna mensaje correcto', () {
      final authService = TestableAuthService();
      final exception = FirebaseAuthException(
        code: 'email-already-in-use',
        message: 'Email already in use.',
      );

      final errorMessage = authService.handleAuthError(exception);
      expect(errorMessage, 'Ya existe una cuenta con este correo');
    });

    test('handleAuthError - weak-password retorna mensaje correcto', () {
      final authService = TestableAuthService();
      final exception = FirebaseAuthException(
        code: 'weak-password',
        message: 'Password is too weak.',
      );

      final errorMessage = authService.handleAuthError(exception);
      expect(errorMessage, 'La contraseña debe tener al menos 6 caracteres');
    });

    test('handleAuthError - código desconocido retorna mensaje genérico', () {
      final authService = TestableAuthService();
      final exception = FirebaseAuthException(
        code: 'unknown-error',
        message: 'Some unknown error',
      );

      final errorMessage = authService.handleAuthError(exception);
      expect(errorMessage, 'Error: Some unknown error');
    });
  });

  group('AuthService - Pruebas con Mocks', () {
    late MockFirebaseAuth mockFirebaseAuth;
    late TestableAuthService authService;

    setUp(() {
      mockFirebaseAuth = MockFirebaseAuth();
      authService = TestableAuthService(testAuth: mockFirebaseAuth);
    });

    test('isLoggedIn retorna false cuando no hay usuario', () {
      when(mockFirebaseAuth.currentUser).thenReturn(null);
      expect(authService.isLoggedIn, false);
    });

    test('isLoggedIn retorna true cuando hay usuario', () {
      final mockUser = MockUser();
      when(mockFirebaseAuth.currentUser).thenReturn(mockUser);
      expect(authService.isLoggedIn, true);
    });

    test('currentUser retorna el usuario del mock', () {
      final mockUser = MockUser();
      when(mockFirebaseAuth.currentUser).thenReturn(mockUser);
      expect(authService.currentUser, mockUser);
    });
  });
}
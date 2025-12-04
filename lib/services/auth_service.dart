import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AuthService with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;
  bool get isLoggedIn => _auth.currentUser != null;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<User?> signInWithEmail(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      notifyListeners();
      return result.user;
    } on FirebaseAuthException catch (e) {
      throw handleAuthError(e); // Cambiado a público
    }
  }

  Future<User?> signUpWithEmail(String email, String password) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      notifyListeners();
      return result.user;
    } on FirebaseAuthException catch (e) {
      throw handleAuthError(e); // Cambiado a público
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    notifyListeners();
  }

  // CAMBIO: Método ahora es público para pruebas
  String handleAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email': return 'Correo inválido';
      case 'user-not-found': return 'No existe cuenta con este correo';
      case 'wrong-password': return 'Contraseña incorrecta';
      case 'email-already-in-use': return 'Ya existe una cuenta con este correo';
      case 'weak-password': return 'La contraseña debe tener al menos 6 caracteres';
      default: return 'Error: ${e.message}';
    }
  }
}
class TestableAuthService with ChangeNotifier {
  // Permitir inyectar FirebaseAuth para pruebas
  final FirebaseAuth? testAuth;

  TestableAuthService({this.testAuth});

  FirebaseAuth get _auth => testAuth ?? FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;
  bool get isLoggedIn => _auth.currentUser != null;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<User?> signInWithEmail(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      notifyListeners();
      return result.user;
    } on FirebaseAuthException catch (e) {
      throw handleAuthError(e);
    }
  }

  Future<User?> signUpWithEmail(String email, String password) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      notifyListeners();
      return result.user;
    } on FirebaseAuthException catch (e) {
      throw handleAuthError(e);
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    notifyListeners();
  }

  String handleAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email': return 'Correo inválido';
      case 'user-not-found': return 'No existe cuenta con este correo';
      case 'wrong-password': return 'Contraseña incorrecta';
      case 'email-already-in-use': return 'Ya existe una cuenta con este correo';
      case 'weak-password': return 'La contraseña debe tener al menos 6 caracteres';
      default: return 'Error: ${e.message}';
    }
  }
}
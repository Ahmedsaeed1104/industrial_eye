// lib/features/auth/auth_service.dart
// ignore_for_file: avoid_print

import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Sign in using email & password.
  /// Throws FirebaseAuthException on failure.
  static Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  /// Optional: create account with email & password (kept simple).
  /// Remove this if you don't want signup in your app.
  static Future<UserCredential> signup({
    required String email,
    required String password,
  }) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  /// Sign out current user.
  static Future<void> logout() async {
    await _auth.signOut();
  }
}

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    this.displayName,
  });

  final String uid;
  final String email;
  final String? displayName;

  String get label {
    final name = displayName?.trim();
    if (name != null && name.isNotEmpty) {
      return name;
    }
    return email.isNotEmpty ? email : 'User';
  }
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class AuthService {
  bool get isConfigured;
  AppUser? get currentUser;
  Stream<AppUser?> get authStateChanges;

  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AppUser> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  });

  Future<AppUser> signInWithGoogle();

  Future<void> sendPasswordResetEmail(String email);

  Future<void> signOut();
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService({required this.isConfigured});

  @override
  final bool isConfigured;

  FirebaseAuth get _auth => FirebaseAuth.instance;

  AppUser _mapUser(User user) {
    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
    );
  }

  void _ensureConfigured() {
    if (!isConfigured) {
      throw const AuthException(
        'Firebase is not configured yet. Run "flutterfire configure" to connect your Firebase project.',
      );
    }
  }

  AuthException _mapFirebaseError(FirebaseAuthException e) {
    return AuthException(switch (e.code) {
      'invalid-credential' => 'Incorrect email or password.',
      'user-not-found' => 'No account found with this email.',
      'wrong-password' => 'Incorrect password.',
      'email-already-in-use' => 'An account already exists with this email.',
      'weak-password' => 'Password is too weak (use at least 6 characters).',
      'invalid-email' => 'Please enter a valid email address.',
      'popup-closed-by-user' => 'Sign-in cancelled.',
      _ => e.message ?? 'Authentication failed. Please try again.',
    });
  }

  @override
  AppUser? get currentUser {
    if (!isConfigured) {
      return null;
    }
    final user = _auth.currentUser;
    return user == null ? null : _mapUser(user);
  }

  @override
  Stream<AppUser?> get authStateChanges {
    if (!isConfigured) {
      return const Stream<AppUser?>.empty();
    }
    return _auth
        .authStateChanges()
        .map((user) => user == null ? null : _mapUser(user));
  }

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    _ensureConfigured();
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        throw const AuthException('Sign-in failed. Please try again.');
      }
      return _mapUser(user);
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  @override
  Future<AppUser> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    _ensureConfigured();
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        throw const AuthException('Sign-up failed. Please try again.');
      }
      final name = displayName?.trim();
      if (name != null && name.isNotEmpty) {
        await user.updateDisplayName(name);
      }
      return AppUser(
        uid: user.uid,
        email: user.email ?? email.trim(),
        displayName: name?.isNotEmpty == true ? name : user.displayName,
      );
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    _ensureConfigured();
    try {
      final provider = GoogleAuthProvider();
      final cred = kIsWeb
          ? await _auth.signInWithPopup(provider)
          : await _auth.signInWithProvider(provider);
      final user = cred.user;
      if (user == null) {
        throw const AuthException('Google sign-in failed.');
      }
      return _mapUser(user);
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    _ensureConfigured();
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  @override
  Future<void> signOut() async {
    if (!isConfigured) {
      return;
    }
    await _auth.signOut();
  }
}

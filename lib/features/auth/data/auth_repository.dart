import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Дані користувача, потрібні інтерфейсу (не залежать від Firebase).
class AppUser {
  final String id;
  final String email;
  final String? displayName;
  final String? photoUrl;

  const AppUser({
    required this.id,
    required this.email,
    this.displayName,
    this.photoUrl,
  });

  String get name =>
      (displayName == null || displayName!.isEmpty) ? 'Angler' : displayName!;
}

/// Помилка автентифікації з повідомленням, зрозумілим користувачу.
class AuthFailure implements Exception {
  final String code;
  final String message;
  const AuthFailure(this.code, this.message);

  bool get requiresRecentLogin => code == 'requires-recent-login';

  @override
  String toString() => message;
}

/// Контракт роботи з автентифікацією. BLoC залежать лише від нього,
/// тому реалізацію можна замінити (наприклад, на тестову).
abstract interface class AuthRepository {
  Stream<AppUser?> userChanges();
  AppUser? get currentUser;

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  });
  Future<void> signIn({required String email, required String password});
  Future<void> sendPasswordReset({required String email});
  Future<void> signOut();

  Future<void> updateDisplayName(String name);
  Future<void> updatePhotoUrl(String url);
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}

/// Реалізація на Firebase Authentication (перенесена з лабораторної №4).
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseAnalytics? analytics})
      : _auth = auth ?? FirebaseAuth.instance,
        _analytics = analytics ?? FirebaseAnalytics.instance;

  final FirebaseAuth _auth;
  final FirebaseAnalytics _analytics;

  AppUser? _map(User? user) => user == null
      ? null
      : AppUser(
          id: user.uid,
          email: user.email ?? '',
          displayName: user.displayName,
          photoUrl: user.photoURL,
        );

  @override
  AppUser? get currentUser => _map(_auth.currentUser);

  /// Потік змін стану користувача: вхід, вихід, оновлення профілю.
  @override
  Stream<AppUser?> userChanges() => _auth.userChanges().map(_map);

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await cred.user?.updateDisplayName(name.trim());
      await _analytics.logSignUp(signUpMethod: 'email');
    } on FirebaseAuthException catch (e) {
      throw _failure(e);
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _analytics.logLogin(loginMethod: 'email');
    } on FirebaseAuthException catch (e) {
      throw _failure(e);
    }
  }

  @override
  Future<void> sendPasswordReset({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _failure(e);
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> updateDisplayName(String name) async {
    try {
      await _requireUser().updateDisplayName(name.trim());
    } on FirebaseAuthException catch (e) {
      throw _failure(e);
    }
  }

  @override
  Future<void> updatePhotoUrl(String url) async {
    try {
      await _requireUser().updatePhotoURL(url);
    } on FirebaseAuthException catch (e) {
      throw _failure(e);
    }
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _requireUser();
    final email = user.email;
    if (email == null) {
      throw const AuthFailure(
          'no-email', 'Password change is not available for this account.');
    }
    try {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw const AuthFailure(
            'wrong-password', 'The current password is incorrect.');
      }
      throw _failure(e);
    }
  }

  User _requireUser() {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthFailure('no-user', 'You are not signed in.');
    }
    return user;
  }

  AuthFailure _failure(FirebaseAuthException e) {
    final message = switch (e.code) {
      'invalid-email' => 'The email address is not valid.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' =>
        'Login failed. Check your email and password.',
      'user-disabled' => 'This account has been disabled.',
      'email-already-in-use' => 'An account with this email already exists.',
      'weak-password' => 'The password is too weak.',
      'too-many-requests' => 'Too many attempts. Please try again later.',
      'network-request-failed' => 'Network error. Please check your connection.',
      'requires-recent-login' =>
        'For security reasons, please log in again and repeat the action.',
      _ => 'Something went wrong. Please try again.',
    };
    return AuthFailure(e.code, message);
  }
}

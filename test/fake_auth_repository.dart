import 'dart:async';

import 'package:fishing_diary/features/auth/data/auth_repository.dart';

/// Тестова реалізація AuthRepository без Firebase (зберігає все в пам'яті).
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AppUser? user, this.delay = Duration.zero}) : _user = user; // ignore: prefer_initializing_formals

  final Duration delay;
  final _controller = StreamController<AppUser?>.broadcast();
  final Map<String, String> _passwords = {'angler@example.com': 'Fishing123'};
  AppUser? _user;

  void _emit(AppUser? user) {
    _user = user;
    _controller.add(user);
  }

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> userChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    await Future<void>.delayed(delay);
    if (_passwords[email.trim()] != password) {
      throw const AuthFailure(
          'invalid-credential', 'Login failed. Check your email and password.');
    }
    _emit(AppUser(id: 'u1', email: email.trim(), displayName: 'Dmytro Pidkostelnyi'));
  }

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(delay);
    if (_passwords.containsKey(email.trim())) {
      throw const AuthFailure(
          'email-already-in-use', 'An account with this email already exists.');
    }
    _passwords[email.trim()] = password;
    _emit(AppUser(id: 'u${_passwords.length}', email: email.trim(), displayName: name));
  }

  @override
  Future<void> sendPasswordReset({required String email}) =>
      Future<void>.delayed(delay);

  @override
  Future<void> signOut() async => _emit(null);

  @override
  Future<void> updateDisplayName(String name) async {
    await Future<void>.delayed(delay);
    final u = _user!;
    _emit(AppUser(id: u.id, email: u.email, displayName: name, photoUrl: u.photoUrl));
  }

  @override
  Future<void> updatePhotoUrl(String url) async {
    await Future<void>.delayed(delay);
    final u = _user!;
    _emit(AppUser(id: u.id, email: u.email, displayName: u.displayName, photoUrl: url));
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await Future<void>.delayed(delay);
    if (_passwords[_user!.email] != currentPassword) {
      throw const AuthFailure('wrong-password', 'The current password is incorrect.');
    }
    _passwords[_user!.email] = newPassword;
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/auth_repository.dart';

// Події
sealed class AuthEvent {}

/// Починає стежити за сеансом користувача.
class AuthStarted extends AuthEvent {}

class AuthSignOutRequested extends AuthEvent {}

// Стан
enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState {
  final AuthStatus status;
  final AppUser? user;

  const AuthState({this.status = AuthStatus.unknown, this.user});
}

/// Сеанс користувача на рівні всього застосунку.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _repository;

  AuthBloc(this._repository) : super(const AuthState()) {
    on<AuthStarted>((event, emit) {
      return emit.forEach<AppUser?>(
        _repository.userChanges(),
        onData: (user) => AuthState(
          status: user == null
              ? AuthStatus.unauthenticated
              : AuthStatus.authenticated,
          user: user,
        ),
      );
    });
    on<AuthSignOutRequested>((event, emit) => _repository.signOut());
  }
}

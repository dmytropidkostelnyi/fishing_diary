import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/auth_repository.dart';

// Події
sealed class AuthFormEvent {}

class LoginSubmitted extends AuthFormEvent {
  final String email;
  final String password;
  LoginSubmitted({required this.email, required this.password});
}

class RegisterSubmitted extends AuthFormEvent {
  final String name;
  final String email;
  final String password;
  RegisterSubmitted({
    required this.name,
    required this.email,
    required this.password,
  });
}

class PasswordResetSubmitted extends AuthFormEvent {
  final String email;
  PasswordResetSubmitted(this.email);
}

// Стан
enum AuthFormStatus { initial, loading, success, failure }

class AuthFormState {
  final AuthFormStatus status;
  final String? message;

  const AuthFormState({this.status = AuthFormStatus.initial, this.message});

  bool get isLoading => status == AuthFormStatus.loading;
}

/// Стан форм входу, реєстрації та відновлення пароля.
class AuthFormBloc extends Bloc<AuthFormEvent, AuthFormState> {
  final AuthRepository _repository;

  AuthFormBloc(this._repository) : super(const AuthFormState()) {
    on<LoginSubmitted>(
      (event, emit) => _run(
        emit,
        () => _repository.signIn(email: event.email, password: event.password),
      ),
    );
    on<RegisterSubmitted>(
      (event, emit) => _run(
        emit,
        () => _repository.signUp(
          name: event.name,
          email: event.email,
          password: event.password,
        ),
      ),
    );
    on<PasswordResetSubmitted>(
      (event, emit) => _run(
        emit,
        () => _repository.sendPasswordReset(email: event.email),
        successMessage: 'Instructions have been sent to your email.',
      ),
    );
  }

  Future<void> _run(
    Emitter<AuthFormState> emit,
    Future<void> Function() action, {
    String? successMessage,
  }) async {
    // Блокування повторного надсилання форми.
    if (state.isLoading) return;
    emit(const AuthFormState(status: AuthFormStatus.loading));
    try {
      await action();
      emit(AuthFormState(
          status: AuthFormStatus.success, message: successMessage));
    } on AuthFailure catch (e) {
      emit(AuthFormState(status: AuthFormStatus.failure, message: e.message));
    }
  }
}

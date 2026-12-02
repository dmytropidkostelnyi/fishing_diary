import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/data/auth_repository.dart';
import '../../diary/data/diary_failure.dart';
import '../../diary/data/storage_repository.dart';

// Події
sealed class ProfileEvent {}

/// Завантажує дані профілю й надалі стежить за їхніми змінами.
class ProfileStarted extends ProfileEvent {}

class ProfileNameSubmitted extends ProfileEvent {
  final String name;
  ProfileNameSubmitted(this.name);
}

class ProfilePhotoSubmitted extends ProfileEvent {
  final String url;
  ProfilePhotoSubmitted(this.url);
}

/// Фото з пристрою: завантажується у Firebase Storage, посилання — у профіль.
class ProfilePhotoUploadRequested extends ProfileEvent {
  final Uint8List bytes;
  final String fileName;
  ProfilePhotoUploadRequested(this.bytes, this.fileName);
}

class ProfilePasswordSubmitted extends ProfileEvent {
  final String currentPassword;
  final String newPassword;
  ProfilePasswordSubmitted({
    required this.currentPassword,
    required this.newPassword,
  });
}

// Стан
enum ProfileAction { none, name, photo, password }

enum ProfileStatus { idle, inProgress, success, failure }

class ProfileState {
  final AppUser? user;
  final ProfileAction action;
  final ProfileStatus status;
  final String? message;

  const ProfileState({
    this.user,
    this.action = ProfileAction.none,
    this.status = ProfileStatus.idle,
    this.message,
  });

  bool isBusy(ProfileAction value) =>
      action == value && status == ProfileStatus.inProgress;

  /// Чи щойно завершилась дія [value] (для одноразових реакцій UI).
  static bool finished(
    ProfileState previous,
    ProfileState current,
    ProfileAction value,
  ) =>
      current.action == value &&
      previous.status != current.status &&
      (current.status == ProfileStatus.success ||
          current.status == ProfileStatus.failure);
}

/// Завантаження та редагування профілю користувача.
class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final AuthRepository _repository;
  final StorageRepository _storage;

  ProfileBloc(this._repository, this._storage) : super(const ProfileState()) {
    on<ProfileStarted>((event, emit) {
      return emit.forEach<AppUser?>(
        _repository.userChanges(),
        onData: (user) => ProfileState(
          user: user,
          action: state.action,
          status: state.status,
          message: state.message,
        ),
      );
    });
    on<ProfileNameSubmitted>(
      (event, emit) => _run(emit, ProfileAction.name, 'Profile updated',
          () => _repository.updateDisplayName(event.name)),
    );
    on<ProfilePhotoSubmitted>(
      (event, emit) => _run(emit, ProfileAction.photo, 'Profile photo updated',
          () => _repository.updatePhotoUrl(event.url)),
    );
    on<ProfilePhotoUploadRequested>(
      (event, emit) => _run(emit, ProfileAction.photo, 'Profile photo updated',
          () async {
        final user = _repository.currentUser;
        if (user == null) throw const AuthFailure('no-user', 'You are not signed in.');
        final String url;
        try {
          url = await _storage.uploadImage(
            folder: 'users/${user.id}/avatar',
            bytes: event.bytes,
            fileName: event.fileName,
          );
        } on DiaryFailure catch (e) {
          throw AuthFailure('upload-failed', e.message);
        }
        await _repository.updatePhotoUrl(url);
      }),
    );
    on<ProfilePasswordSubmitted>(
      (event, emit) => _run(
        emit,
        ProfileAction.password,
        'Password changed successfully',
        () => _repository.changePassword(
          currentPassword: event.currentPassword,
          newPassword: event.newPassword,
        ),
      ),
    );
  }

  Future<void> _run(
    Emitter<ProfileState> emit,
    ProfileAction action,
    String successMessage,
    Future<void> Function() request,
  ) async {
    if (state.status == ProfileStatus.inProgress) return;
    emit(ProfileState(
        user: state.user, action: action, status: ProfileStatus.inProgress));
    try {
      await request();
      emit(ProfileState(
        user: _repository.currentUser ?? state.user,
        action: action,
        status: ProfileStatus.success,
        message: successMessage,
      ));
    } on AuthFailure catch (e) {
      emit(ProfileState(
        user: state.user,
        action: action,
        status: ProfileStatus.failure,
        message: e.message,
      ));
    }
  }
}

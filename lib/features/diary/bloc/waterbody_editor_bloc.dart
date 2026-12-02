import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/diary_failure.dart';
import '../data/storage_repository.dart';
import '../data/waterbodies_repository.dart';
import '../models/diary_models.dart';

// Події
sealed class WaterbodyEditorEvent {}

class WaterbodyCoverPicked extends WaterbodyEditorEvent {
  final Uint8List bytes;
  final String fileName;
  WaterbodyCoverPicked(this.bytes, this.fileName);
}

class WaterbodyCoverRemoved extends WaterbodyEditorEvent {}

class WaterbodyCreateRequested extends WaterbodyEditorEvent {
  final Waterbody waterbody;
  WaterbodyCreateRequested(this.waterbody);
}

class WaterbodyUpdateRequested extends WaterbodyEditorEvent {
  final Waterbody waterbody;
  WaterbodyUpdateRequested(this.waterbody);
}

// Стани
enum WaterbodyEditorStatus { editing, uploading, saving, success, failure }

class WaterbodyEditorState {
  final WaterbodyEditorStatus status;
  final String? coverUrl;
  final String? message;

  const WaterbodyEditorState({
    this.status = WaterbodyEditorStatus.editing,
    this.coverUrl,
    this.message,
  });

  bool get isBusy =>
      status == WaterbodyEditorStatus.uploading ||
      status == WaterbodyEditorStatus.saving;
}

/// Створення та редагування водойми з обкладинкою у Firebase Storage.
class WaterbodyEditorBloc
    extends Bloc<WaterbodyEditorEvent, WaterbodyEditorState> {
  WaterbodyEditorBloc({
    required WaterbodiesRepository waterbodies,
    required StorageRepository storage,
    required this.uid,
    Waterbody? initial,
  })  : _waterbodies = waterbodies,
        _storage = storage,
        waterbodyId = initial?.id ?? waterbodies.newWaterbodyId(uid),
        super(WaterbodyEditorState(coverUrl: initial?.photoUrl)) {
    on<WaterbodyCoverPicked>(_onCoverPicked);
    on<WaterbodyCoverRemoved>(
        (event, emit) => emit(const WaterbodyEditorState()));
    on<WaterbodyCreateRequested>(
        (event, emit) => _save(emit, event.waterbody, isNew: true));
    on<WaterbodyUpdateRequested>(
        (event, emit) => _save(emit, event.waterbody, isNew: false));
  }

  final WaterbodiesRepository _waterbodies;
  final StorageRepository _storage;
  final String uid;
  final String waterbodyId;

  Future<void> _onCoverPicked(
      WaterbodyCoverPicked event, Emitter<WaterbodyEditorState> emit) async {
    if (state.isBusy) return;
    final previous = state.coverUrl;
    emit(WaterbodyEditorState(
        status: WaterbodyEditorStatus.uploading, coverUrl: previous));
    try {
      final url = await _storage.uploadImage(
        folder: 'users/$uid/waterbodies/$waterbodyId',
        bytes: event.bytes,
        fileName: event.fileName,
      );
      emit(WaterbodyEditorState(coverUrl: url));
    } on DiaryFailure catch (e) {
      emit(WaterbodyEditorState(coverUrl: previous, message: e.message));
    }
  }

  Future<void> _save(
    Emitter<WaterbodyEditorState> emit,
    Waterbody waterbody, {
    required bool isNew,
  }) async {
    if (state.isBusy) return;
    final cover = state.coverUrl;
    emit(WaterbodyEditorState(
        status: WaterbodyEditorStatus.saving, coverUrl: cover));
    try {
      // copyWith не вміє скидати поле в null, тому створюємо об'єкт заново.
      final data = Waterbody(
        id: waterbodyId,
        name: waterbody.name,
        type: waterbody.type,
        region: waterbody.region,
        description: waterbody.description,
        latitude: waterbody.latitude,
        longitude: waterbody.longitude,
        photoUrl: cover,
      );
      if (isNew) {
        await _waterbodies.addWaterbody(uid, data);
      } else {
        await _waterbodies.updateWaterbody(uid, data);
      }
      emit(WaterbodyEditorState(
        status: WaterbodyEditorStatus.success,
        coverUrl: cover,
        message: isNew ? 'Waterbody created' : 'Waterbody updated',
      ));
    } on DiaryFailure catch (e) {
      emit(WaterbodyEditorState(
          status: WaterbodyEditorStatus.failure,
          coverUrl: cover,
          message: e.message));
    }
  }
}

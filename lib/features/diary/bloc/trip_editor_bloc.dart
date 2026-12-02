import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/diary_failure.dart';
import '../data/storage_repository.dart';
import '../data/trips_repository.dart';
import '../models/diary_models.dart';

// Події
sealed class TripEditorEvent {}

/// Додати фото до виїзду: файл одразу завантажується у хмарне сховище.
class TripPhotoAdded extends TripEditorEvent {
  final Uint8List bytes;
  final String fileName;
  TripPhotoAdded(this.bytes, this.fileName);
}

class TripPhotoRemoved extends TripEditorEvent {
  final String url;
  TripPhotoRemoved(this.url);
}

/// Фото трофея з діалогу улову.
class CatchPhotoAdded extends TripEditorEvent {
  final Uint8List bytes;
  final String fileName;
  CatchPhotoAdded(this.bytes, this.fileName);
}

/// Діалог улову відкрито: [url] — уже наявне фото трофея або null.
class CatchPhotoReset extends TripEditorEvent {
  final String? url;
  CatchPhotoReset(this.url);
}

class TripCreateRequested extends TripEditorEvent {
  final Trip trip;
  TripCreateRequested(this.trip);
}

class TripUpdateRequested extends TripEditorEvent {
  final Trip trip;
  TripUpdateRequested(this.trip);
}

// Стани
sealed class TripEditorState {
  /// Фото, вже завантажені у сховище для цього виїзду.
  final List<String> photoUrls;
  final int uploading;

  /// Фото трофея, що редагується в діалозі улову.
  final String? catchPhotoUrl;
  final bool catchUploading;

  const TripEditorState(
    this.photoUrls, {
    this.uploading = 0,
    this.catchPhotoUrl,
    this.catchUploading = false,
  });

  bool get isUploading => uploading > 0 || catchUploading;
}

/// Форма відкрита й готова до редагування.
class TripEditing extends TripEditorState {
  final String? photoError;
  const TripEditing(
    super.photoUrls, {
    super.uploading,
    super.catchPhotoUrl,
    super.catchUploading,
    this.photoError,
  });
}

/// Виїзд створюється / оновлюється у Firestore.
class TripSaving extends TripEditorState {
  final bool isNew;
  const TripSaving(super.photoUrls, {required this.isNew});
}

class TripSaveSuccess extends TripEditorState {
  final bool isNew;
  const TripSaveSuccess(super.photoUrls, {required this.isNew});

  String get message => isNew ? 'Trip created' : 'Trip updated';
}

class TripSaveError extends TripEditorState {
  final String message;
  const TripSaveError(super.photoUrls, this.message);
}

/// Створення та редагування виїзду разом із фото виїзду та трофеїв.
class TripEditorBloc extends Bloc<TripEditorEvent, TripEditorState> {
  TripEditorBloc({
    required TripsRepository trips,
    required StorageRepository storage,
    required this.uid,
    Trip? initial,
  })  : _trips = trips,
        _storage = storage,
        tripId = initial?.id ?? trips.newTripId(uid),
        super(TripEditing(initial?.photoUrls ?? const [])) {
    on<TripPhotoAdded>(_onPhotoAdded);
    on<TripPhotoRemoved>((event, emit) => emit(_editing(
        photos: state.photoUrls.where((u) => u != event.url).toList())));
    on<CatchPhotoAdded>(_onCatchPhotoAdded);
    on<CatchPhotoReset>((event, emit) => emit(TripEditing(state.photoUrls,
        uploading: state.uploading, catchPhotoUrl: event.url)));
    on<TripCreateRequested>((event, emit) => _save(emit, event.trip, isNew: true));
    on<TripUpdateRequested>((event, emit) => _save(emit, event.trip, isNew: false));
  }

  final TripsRepository _trips;
  final StorageRepository _storage;
  final String uid;

  /// Ідентифікатор документа відомий заздалегідь — фото кладуться
  /// у теку users/{uid}/trips/{tripId}/ ще до створення запису.
  final String tripId;

  String get _folder => 'users/$uid/trips/$tripId';

  /// Новий стан редагування зі збереженням решти полів.
  TripEditing _editing({
    List<String>? photos,
    int? uploading,
    String? catchPhotoUrl,
    bool? catchUploading,
    String? photoError,
  }) =>
      TripEditing(
        photos ?? state.photoUrls,
        uploading: uploading ?? state.uploading,
        catchPhotoUrl: catchPhotoUrl ?? state.catchPhotoUrl,
        catchUploading: catchUploading ?? state.catchUploading,
        photoError: photoError,
      );

  Future<void> _onPhotoAdded(
      TripPhotoAdded event, Emitter<TripEditorState> emit) async {
    emit(_editing(uploading: state.uploading + 1));
    try {
      final url = await _storage.uploadImage(
          folder: _folder, bytes: event.bytes, fileName: event.fileName);
      emit(_editing(
          photos: [...state.photoUrls, url], uploading: state.uploading - 1));
    } on DiaryFailure catch (e) {
      emit(_editing(uploading: state.uploading - 1, photoError: e.message));
    }
  }

  Future<void> _onCatchPhotoAdded(
      CatchPhotoAdded event, Emitter<TripEditorState> emit) async {
    if (state.catchUploading) return;
    emit(_editing(catchUploading: true));
    try {
      final url = await _storage.uploadImage(
          folder: '$_folder/catches', bytes: event.bytes, fileName: event.fileName);
      emit(_editing(catchPhotoUrl: url, catchUploading: false));
    } on DiaryFailure catch (e) {
      emit(_editing(catchUploading: false, photoError: e.message));
    }
  }

  Future<void> _save(
    Emitter<TripEditorState> emit,
    Trip trip, {
    required bool isNew,
  }) async {
    // Не зберігаємо, доки йде завантаження фото або попереднє збереження.
    if (state is TripSaving || state.isUploading) return;
    final photos = state.photoUrls;
    emit(TripSaving(photos, isNew: isNew));
    try {
      final data = trip.copyWith(id: tripId, photoUrls: photos);
      if (isNew) {
        await _trips.addTrip(uid, data);
      } else {
        await _trips.updateTrip(uid, data);
      }
      emit(TripSaveSuccess(photos, isNew: isNew));
    } on DiaryFailure catch (e) {
      emit(TripSaveError(photos, e.message));
    }
  }
}

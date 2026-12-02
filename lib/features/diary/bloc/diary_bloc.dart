import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/data/auth_repository.dart';
import '../data/diary_failure.dart';
import '../data/gear_repository.dart';
import '../data/trips_repository.dart';
import '../data/user_data_repository.dart';
import '../data/waterbodies_repository.dart';
import '../models/diary_models.dart';

// Події
sealed class DiaryEvent {}

/// Зміна сеансу: вхід іншого користувача або вихід.
sealed class DiarySessionEvent extends DiaryEvent {}

/// Підписується на колекції Firestore користувача, який увійшов.
class DiaryStarted extends DiarySessionEvent {
  final AppUser user;
  DiaryStarted(this.user);
}

/// Очищує дані після виходу з облікового запису.
class DiaryCleared extends DiarySessionEvent {}

class TripDeleted extends DiaryEvent {
  final String tripId;
  TripDeleted(this.tripId);
}

class WaterbodyDeleted extends DiaryEvent {
  final String waterbodyId;
  WaterbodyDeleted(this.waterbodyId);
}

class GearSaved extends DiaryEvent {
  final Gear gear;
  GearSaved(this.gear);
}

class GearDeleted extends DiaryEvent {
  final String gearId;
  GearDeleted(this.gearId);
}

// Стан
enum DiaryStatus { initial, loading, ready, failure }

enum DiaryOperation { none, deleteTrip, deleteWaterbody, saveGear, deleteGear }

enum OperationStatus { idle, inProgress, success, failure }

class DiaryState {
  final DiaryStatus status;
  final DiaryData data;
  final DiaryOperation operation;
  final OperationStatus operationStatus;
  final String? message;

  const DiaryState({
    this.status = DiaryStatus.initial,
    this.data = const DiaryData(),
    this.operation = DiaryOperation.none,
    this.operationStatus = OperationStatus.idle,
    this.message,
  });

  DiaryState copyWith({
    DiaryStatus? status,
    DiaryData? data,
    DiaryOperation? operation,
    OperationStatus? operationStatus,
    String? message,
  }) =>
      DiaryState(
        status: status ?? this.status,
        data: data ?? this.data,
        operation: operation ?? this.operation,
        operationStatus: operationStatus ?? this.operationStatus,
        message: message,
      );

  List<Trip> get trips => data.trips;
  List<Waterbody> get waterbodies => data.waterbodies;
  List<Gear> get gear => data.gear;

  bool get isBusy => operationStatus == OperationStatus.inProgress;
  bool isBusyWith(DiaryOperation value) => isBusy && operation == value;

  Trip? tripById(String id) => _find(trips, (e) => e.id == id);
  Waterbody? waterbodyById(String id) => _find(waterbodies, (e) => e.id == id);
  Gear? gearById(String id) => _find(gear, (e) => e.id == id);

  String waterbodyName(String id) => waterbodyById(id)?.name ?? 'Unknown water';

  List<Trip> tripsAt(String waterbodyId) =>
      trips.where((e) => e.waterbodyId == waterbodyId).toList();

  List<Trip> tripsWithGear(String gearId) =>
      trips.where((e) => e.gearIds.contains(gearId)).toList();

  List<Gear> gearOf(Trip trip) =>
      trip.gearIds.map(gearById).whereType<Gear>().toList();

  static T? _find<T>(List<T> list, bool Function(T) test) {
    for (final e in list) {
      if (test(e)) return e;
    }
    return null;
  }

  /// Чи щойно завершилась операція [operation].
  static bool finished(
    DiaryState previous,
    DiaryState current,
    DiaryOperation operation,
  ) =>
      current.operation == operation &&
      previous.operationStatus != current.operationStatus &&
      (current.operationStatus == OperationStatus.success ||
          current.operationStatus == OperationStatus.failure);
}

/// Завантаження списків із Cloud Firestore (у реальному часі) та видалення.
/// Створення й редагування виїздів і водойм виконують TripEditorBloc
/// та WaterbodyEditorBloc — зміни повертаються сюди через потоки Firestore.
class DiaryBloc extends Bloc<DiaryEvent, DiaryState> {
  final TripsRepository _trips;
  final WaterbodiesRepository _waterbodies;
  final GearRepository _gear;
  final UserDataRepository _userData;
  String? _uid;

  DiaryBloc({
    required TripsRepository trips,
    required WaterbodiesRepository waterbodies,
    required GearRepository gear,
    required UserDataRepository userData,
  })  : _trips = trips,
        _waterbodies = waterbodies,
        _gear = gear,
        _userData = userData,
        super(const DiaryState()) {
    // restartable: при зміні сеансу попередня підписка на Firestore скасовується.
    on<DiarySessionEvent>(_onSession, transformer: restartable());
    on<TripDeleted>((event, emit) => _mutate(emit, DiaryOperation.deleteTrip,
        'Trip deleted', (uid) => _trips.deleteTrip(uid, event.tripId)));
    on<WaterbodyDeleted>((event, emit) => _mutate(
        emit,
        DiaryOperation.deleteWaterbody,
        'Waterbody deleted',
        (uid) => _waterbodies.deleteWaterbody(uid, event.waterbodyId)));
    on<GearSaved>((event, emit) => _mutate(emit, DiaryOperation.saveGear,
        'Gear saved', (uid) => _gear.saveGear(uid, event.gear)));
    on<GearDeleted>((event, emit) => _mutate(emit, DiaryOperation.deleteGear,
        'Gear deleted', (uid) => _gear.deleteGear(uid, event.gearId)));
  }

  Future<void> _onSession(
      DiarySessionEvent event, Emitter<DiaryState> emit) async {
    if (event is! DiaryStarted) {
      _uid = null;
      emit(const DiaryState());
      return;
    }
    final uid = event.user.id;
    _uid = uid;
    emit(const DiaryState(status: DiaryStatus.loading));
    try {
      await _userData.prepare(event.user);
    } on Object {
      emit(const DiaryState(
          status: DiaryStatus.failure,
          message: 'Failed to connect to the cloud database.'));
      return;
    }
    await emit.forEach<DiaryData>(
      _combine(
        _trips.watchTrips(uid),
        _waterbodies.watchWaterbodies(uid),
        _gear.watchGear(uid),
      ),
      onData: (data) => state.copyWith(
        status: DiaryStatus.ready,
        data: data,
        operationStatus: state.operationStatus,
        message: state.message,
      ),
      onError: (error, _) => state.copyWith(
        status: DiaryStatus.failure,
        message: error is DiaryFailure
            ? error.message
            : 'Failed to load data from the cloud.',
      ),
    );
  }

  Future<void> _mutate(
    Emitter<DiaryState> emit,
    DiaryOperation operation,
    String successMessage,
    Future<void> Function(String uid) action,
  ) async {
    final uid = _uid;
    if (uid == null || state.isBusy) return;
    emit(state.copyWith(
        operation: operation, operationStatus: OperationStatus.inProgress));
    try {
      await action(uid);
      emit(state.copyWith(
          operationStatus: OperationStatus.success, message: successMessage));
    } on DiaryFailure catch (e) {
      emit(state.copyWith(
          operationStatus: OperationStatus.failure, message: e.message));
    }
  }

  /// Об'єднує три потоки колекцій: подія надходить, коли всі три
  /// вже мають значення, і далі — після будь-якої зміни.
  static Stream<DiaryData> _combine(
    Stream<List<Trip>> trips,
    Stream<List<Waterbody>> waterbodies,
    Stream<List<Gear>> gear,
  ) {
    late StreamController<DiaryData> controller;
    final subs = <StreamSubscription<Object?>>[];
    List<Trip>? t;
    List<Waterbody>? w;
    List<Gear>? g;
    void push() {
      if (t != null && w != null && g != null) {
        controller.add(DiaryData(trips: t!, waterbodies: w!, gear: g!));
      }
    }

    controller = StreamController<DiaryData>(
      onListen: () {
        subs
          ..add(trips.listen((v) {
            t = v;
            push();
          }, onError: controller.addError))
          ..add(waterbodies
              .listen((v) {
            w = v;
            push();
          }, onError: controller.addError))
          ..add(gear.listen((v) {
            g = v;
            push();
          }, onError: controller.addError));
      },
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
      },
    );
    return controller.stream;
  }
}

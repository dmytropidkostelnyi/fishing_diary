import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/diary_models.dart';
import 'diary_failure.dart';
import 'firestore_paths.dart';

/// Контракт роботи з виїздами користувача.
abstract interface class TripsRepository {
  /// Потік виїздів, відсортованих від найновішого (оновлюється в реальному часі).
  Stream<List<Trip>> watchTrips(String uid);

  /// Новий ідентифікатор документа (потрібен, щоб завантажити фото до створення).
  String newTripId(String uid);

  Future<void> addTrip(String uid, Trip trip);
  Future<void> updateTrip(String uid, Trip trip);
  Future<void> deleteTrip(String uid, String tripId);
}

class FirestoreTripsRepository implements TripsRepository {
  FirestoreTripsRepository(FirebaseFirestore db) : _paths = FirestorePaths(db);

  final FirestorePaths _paths;

  @override
  Stream<List<Trip>> watchTrips(String uid) => _paths
      .trips(uid)
      .orderBy('date', descending: true)
      .snapshots()
      .map((snap) => snap.docs.map((d) => Trip.fromMap(d.id, d.data())).toList())
      .handleError((Object e) =>
          throw const DiaryFailure('Failed to load trips from the cloud.'));

  @override
  String newTripId(String uid) => _paths.trips(uid).doc().id;

  @override
  Future<void> addTrip(String uid, Trip trip) => _guard(() {
        final now = DateTime.now();
        final id = trip.id.isEmpty ? newTripId(uid) : trip.id;
        return _paths
            .trips(uid)
            .doc(id)
            .set(trip.copyWith(createdAt: now, modifiedAt: now).toMap());
      });

  @override
  Future<void> updateTrip(String uid, Trip trip) => _guard(() => _paths
      .trips(uid)
      .doc(trip.id)
      .update(trip.copyWith(modifiedAt: DateTime.now()).toMap()));

  @override
  Future<void> deleteTrip(String uid, String tripId) =>
      _guard(() => _paths.trips(uid).doc(tripId).delete());

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseException catch (e) {
      throw DiaryFailure(e.code == 'permission-denied'
          ? 'You do not have permission to change this trip.'
          : 'Failed to save the trip. Check your connection.');
    }
  }
}

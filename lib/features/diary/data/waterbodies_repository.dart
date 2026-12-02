import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/diary_models.dart';
import 'diary_failure.dart';
import 'firestore_paths.dart';

abstract interface class WaterbodiesRepository {
  Stream<List<Waterbody>> watchWaterbodies(String uid);
  String newWaterbodyId(String uid);
  Future<void> addWaterbody(String uid, Waterbody waterbody);
  Future<void> updateWaterbody(String uid, Waterbody waterbody);

  /// Видаляє водойму. Якщо на ній були виїзди — видалення заборонене.
  Future<void> deleteWaterbody(String uid, String waterbodyId);
}

class FirestoreWaterbodiesRepository implements WaterbodiesRepository {
  FirestoreWaterbodiesRepository(FirebaseFirestore db)
      : _paths = FirestorePaths(db);

  final FirestorePaths _paths;

  @override
  Stream<List<Waterbody>> watchWaterbodies(String uid) => _paths
      .waterbodies(uid)
      .orderBy('name')
      .snapshots()
      .map((s) => s.docs.map((d) => Waterbody.fromMap(d.id, d.data())).toList());

  @override
  String newWaterbodyId(String uid) => _paths.waterbodies(uid).doc().id;

  @override
  Future<void> addWaterbody(String uid, Waterbody waterbody) => _guard(() {
        final id = waterbody.id.isEmpty ? newWaterbodyId(uid) : waterbody.id;
        return _paths.waterbodies(uid).doc(id).set(waterbody.toMap());
      });

  @override
  Future<void> updateWaterbody(String uid, Waterbody waterbody) => _guard(
      () => _paths.waterbodies(uid).doc(waterbody.id).update(waterbody.toMap()));

  @override
  Future<void> deleteWaterbody(String uid, String waterbodyId) => _guard(() async {
        // Запит до підколекції trips: чи є виїзди на цю водойму.
        final used = await _paths
            .trips(uid)
            .where('waterbodyId', isEqualTo: waterbodyId)
            .limit(1)
            .get();
        if (used.docs.isNotEmpty) {
          throw const DiaryFailure(
              'This waterbody is used in trips. Delete those trips first.');
        }
        await _paths.waterbodies(uid).doc(waterbodyId).delete();
      });

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseException {
      throw const DiaryFailure('Failed to save the waterbody.');
    }
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/diary_models.dart';
import 'diary_failure.dart';
import 'firestore_paths.dart';

abstract interface class GearRepository {
  Stream<List<Gear>> watchGear(String uid);
  Future<void> saveGear(String uid, Gear gear);

  /// Видаляє снасть і прибирає її зі всіх виїздів (одним пакетом записів).
  Future<void> deleteGear(String uid, String gearId);
}

class FirestoreGearRepository implements GearRepository {
  FirestoreGearRepository(FirebaseFirestore db) : _paths = FirestorePaths(db);

  final FirestorePaths _paths;

  @override
  Stream<List<Gear>> watchGear(String uid) => _paths
      .gear(uid)
      .snapshots()
      .map((s) => s.docs.map((d) => Gear.fromMap(d.id, d.data())).toList());

  @override
  Future<void> saveGear(String uid, Gear gear) async {
    try {
      final ref = gear.id.isEmpty
          ? _paths.gear(uid).doc()
          : _paths.gear(uid).doc(gear.id);
      await ref.set(gear.toMap());
    } on FirebaseException {
      throw const DiaryFailure('Failed to save the gear.');
    }
  }

  @override
  Future<void> deleteGear(String uid, String gearId) async {
    try {
      final trips =
          await _paths.trips(uid).where('gearIds', arrayContains: gearId).get();
      final batch = _paths.gear(uid).firestore.batch();
      for (final doc in trips.docs) {
        batch.update(doc.reference, {
          'gearIds': FieldValue.arrayRemove([gearId]),
        });
      }
      batch.delete(_paths.gear(uid).doc(gearId));
      await batch.commit();
    } on FirebaseException {
      throw const DiaryFailure('Failed to delete the gear.');
    }
  }
}

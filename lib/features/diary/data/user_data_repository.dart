import 'package:cloud_firestore/cloud_firestore.dart';

import '../../auth/data/auth_repository.dart';
import '../models/diary_models.dart';
import 'diary_seed.dart';
import 'firestore_paths.dart';

/// Документ профілю users/{uid} та початкове заповнення щоденника.
abstract interface class UserDataRepository {
  /// Створює/оновлює документ профілю і, якщо щоденник ще порожній,
  /// записує початкові дані.
  Future<void> prepare(AppUser user);
}

class FirestoreUserDataRepository implements UserDataRepository {
  FirestoreUserDataRepository(this._db) : _paths = FirestorePaths(_db);

  final FirebaseFirestore _db;
  final FirestorePaths _paths;

  @override
  Future<void> prepare(AppUser user) async {
    final ref = _paths.user(user.id);
    final snapshot = await ref.get();
    final seeded = snapshot.data()?['seeded'] == true;

    final batch = _db.batch();
    batch.set(
      ref,
      {
        'email': user.email,
        'displayName': user.displayName,
        'photoUrl': user.photoUrl,
        'lastLoginAt': FieldValue.serverTimestamp(),
        if (!snapshot.exists) 'createdAt': FieldValue.serverTimestamp(),
        'seeded': true,
      },
      SetOptions(merge: true),
    );
    if (!seeded) _writeSeed(batch, user.id, DiarySeed.create());
    await batch.commit();
  }

  void _writeSeed(WriteBatch batch, String uid, DiaryData data) {
    for (final w in data.waterbodies) {
      batch.set(_paths.waterbodies(uid).doc(w.id), w.toMap());
    }
    for (final g in data.gear) {
      batch.set(_paths.gear(uid).doc(g.id), g.toMap());
    }
    for (final t in data.trips) {
      batch.set(_paths.trips(uid).doc(t.id), t.toMap());
    }
  }
}

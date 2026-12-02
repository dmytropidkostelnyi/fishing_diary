import 'package:cloud_firestore/cloud_firestore.dart';

/// Структура бази: users/{uid} та його підколекції trips, waterbodies, gear.
class FirestorePaths {
  FirestorePaths(this._db);

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> user(String uid) =>
      _db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> trips(String uid) =>
      user(uid).collection('trips');

  CollectionReference<Map<String, dynamic>> waterbodies(String uid) =>
      user(uid).collection('waterbodies');

  CollectionReference<Map<String, dynamic>> gear(String uid) =>
      user(uid).collection('gear');
}

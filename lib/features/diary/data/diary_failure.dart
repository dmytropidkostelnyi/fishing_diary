/// Помилка роботи з даними щоденника (Firestore, Storage, REST API).
class DiaryFailure implements Exception {
  final String message;
  const DiaryFailure(this.message);

  @override
  String toString() => message;
}

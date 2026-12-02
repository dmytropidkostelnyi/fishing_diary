import 'dart:async';
import 'dart:typed_data';

import 'package:fishing_diary/features/auth/data/auth_repository.dart';
import 'package:fishing_diary/features/diary/data/diary_failure.dart';
import 'package:fishing_diary/features/diary/data/diary_seed.dart';
import 'package:fishing_diary/features/diary/data/gear_repository.dart';
import 'package:fishing_diary/features/diary/data/storage_repository.dart';
import 'package:fishing_diary/features/diary/data/trips_repository.dart';
import 'package:fishing_diary/features/diary/data/user_data_repository.dart';
import 'package:fishing_diary/features/diary/data/waterbodies_repository.dart';
import 'package:fishing_diary/features/diary/data/weather_repository.dart';
import 'package:fishing_diary/features/diary/models/diary_models.dart';

/// Імітація Firestore у пам'яті: колекції користувачів та потоки змін.
class InMemoryDiaryStore {
  final Map<String, Map<String, Trip>> trips = {};
  final Map<String, Map<String, Waterbody>> waterbodies = {};
  final Map<String, Map<String, Gear>> gear = {};
  final Set<String> seeded = {};
  final _changes = StreamController<void>.broadcast();
  int _ids = 0;

  String newId() => 'id${++_ids}';
  void notify() => _changes.add(null);

  Stream<T> watch<T>(T Function() read) async* {
    yield read();
    yield* _changes.stream.map((_) => read());
  }
}

class FakeUserDataRepository implements UserDataRepository {
  FakeUserDataRepository(this.store);
  final InMemoryDiaryStore store;

  @override
  Future<void> prepare(AppUser user) async {
    if (!store.seeded.add(user.id)) return;
    final seed = DiarySeed.create();
    store.trips[user.id] = {for (final t in seed.trips) t.id: t};
    store.waterbodies[user.id] = {for (final w in seed.waterbodies) w.id: w};
    store.gear[user.id] = {for (final g in seed.gear) g.id: g};
    store.notify();
  }
}

class FakeTripsRepository implements TripsRepository {
  FakeTripsRepository(this.store, {this.delay = Duration.zero});
  final InMemoryDiaryStore store;
  final Duration delay;

  Map<String, Trip> _of(String uid) => store.trips.putIfAbsent(uid, () => {});

  @override
  Stream<List<Trip>> watchTrips(String uid) => store.watch(
      () => _of(uid).values.toList()..sort((a, b) => b.date.compareTo(a.date)));

  @override
  String newTripId(String uid) => store.newId();

  @override
  Future<void> addTrip(String uid, Trip trip) async {
    await Future<void>.delayed(delay);
    final now = DateTime.now();
    _of(uid)[trip.id] = trip.copyWith(createdAt: now, modifiedAt: now);
    store.notify();
  }

  @override
  Future<void> updateTrip(String uid, Trip trip) async {
    await Future<void>.delayed(delay);
    if (!_of(uid).containsKey(trip.id)) {
      throw const DiaryFailure('Trip not found.');
    }
    _of(uid)[trip.id] = trip.copyWith(modifiedAt: DateTime.now());
    store.notify();
  }

  @override
  Future<void> deleteTrip(String uid, String tripId) async {
    await Future<void>.delayed(delay);
    _of(uid).remove(tripId);
    store.notify();
  }
}

class FakeWaterbodiesRepository implements WaterbodiesRepository {
  FakeWaterbodiesRepository(this.store, {this.delay = Duration.zero});
  final InMemoryDiaryStore store;
  final Duration delay;

  Map<String, Waterbody> _of(String uid) =>
      store.waterbodies.putIfAbsent(uid, () => {});

  @override
  Stream<List<Waterbody>> watchWaterbodies(String uid) => store.watch(
      () => _of(uid).values.toList()..sort((a, b) => a.name.compareTo(b.name)));

  @override
  String newWaterbodyId(String uid) => store.newId();

  @override
  Future<void> addWaterbody(String uid, Waterbody waterbody) async {
    await Future<void>.delayed(delay);
    _of(uid)[waterbody.id] = waterbody;
    store.notify();
  }

  @override
  Future<void> updateWaterbody(String uid, Waterbody waterbody) =>
      addWaterbody(uid, waterbody);

  @override
  Future<void> deleteWaterbody(String uid, String waterbodyId) async {
    await Future<void>.delayed(delay);
    if ((store.trips[uid] ?? {}).values.any((t) => t.waterbodyId == waterbodyId)) {
      throw const DiaryFailure(
          'This waterbody is used in trips. Delete those trips first.');
    }
    _of(uid).remove(waterbodyId);
    store.notify();
  }
}

class FakeGearRepository implements GearRepository {
  FakeGearRepository(this.store, {this.delay = Duration.zero});
  final InMemoryDiaryStore store;
  final Duration delay;

  Map<String, Gear> _of(String uid) => store.gear.putIfAbsent(uid, () => {});

  @override
  Stream<List<Gear>> watchGear(String uid) =>
      store.watch(() => _of(uid).values.toList());

  @override
  Future<void> saveGear(String uid, Gear gear) async {
    await Future<void>.delayed(delay);
    final saved = gear.id.isEmpty ? gear.copyWith(id: store.newId()) : gear;
    _of(uid)[saved.id] = saved;
    store.notify();
  }

  @override
  Future<void> deleteGear(String uid, String gearId) async {
    await Future<void>.delayed(delay);
    final trips = store.trips[uid] ?? {};
    for (final e in trips.entries.toList()) {
      trips[e.key] = e.value.copyWith(
          gearIds: e.value.gearIds.where((id) => id != gearId).toList());
    }
    _of(uid).remove(gearId);
    store.notify();
  }
}

/// Сховище файлів у пам'яті; [urlFor] дозволяє підставити власні посилання.
class FakeStorageRepository implements StorageRepository {
  FakeStorageRepository({this.delay = Duration.zero, this.urlFor});
  final Duration delay;
  final String Function(String folder, String fileName, Uint8List bytes)? urlFor;
  final Map<String, Uint8List> files = {};

  @override
  Future<String> uploadImage({
    required String folder,
    required Uint8List bytes,
    required String fileName,
  }) async {
    await Future<void>.delayed(delay);
    if (bytes.isEmpty) throw const DiaryFailure('Failed to upload the image.');
    final url = urlFor?.call(folder, fileName, bytes) ??
        'https://storage.test/$folder/${files.length}_$fileName';
    files[url] = bytes;
    return url;
  }

  @override
  Future<void> deleteByUrl(String url) async => files.remove(url);
}

class FakeWeatherRepository implements WeatherRepository {
  FakeWeatherRepository({this.delay = Duration.zero});
  final Duration delay;

  @override
  Future<Weather> weatherAt({
    required double latitude,
    required double longitude,
    required DateTime time,
  }) async {
    await Future<void>.delayed(delay);
    return const Weather(
        condition: WeatherCondition.cloudy,
        temperatureC: 9,
        windMs: 4,
        pressureHpa: 1016);
  }
}

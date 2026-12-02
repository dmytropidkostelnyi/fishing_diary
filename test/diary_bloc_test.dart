import 'dart:convert';
import 'dart:typed_data';

import 'package:fishing_diary/features/auth/bloc/auth_form_bloc.dart';
import 'package:fishing_diary/features/auth/data/auth_repository.dart';
import 'package:fishing_diary/features/diary/bloc/diary_bloc.dart';
import 'package:fishing_diary/features/diary/bloc/settings_cubit.dart';
import 'package:fishing_diary/features/diary/bloc/trip_editor_bloc.dart';
import 'package:fishing_diary/features/diary/bloc/trips_filter_cubit.dart';
import 'package:fishing_diary/features/diary/bloc/waterbody_editor_bloc.dart';
import 'package:fishing_diary/features/diary/bloc/weather_cubit.dart';
import 'package:fishing_diary/features/diary/data/diary_seed.dart';
import 'package:fishing_diary/features/diary/data/settings_repository.dart';
import 'package:fishing_diary/features/diary/data/weather_repository.dart';
import 'package:fishing_diary/features/diary/models/diary_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fake_diary_repositories.dart';

const _user = AppUser(id: 'u1', email: 'angler@example.com', displayName: 'Angler');

void main() {
  late InMemoryDiaryStore store;
  late FakeTripsRepository trips;
  late FakeWaterbodiesRepository waterbodies;
  late FakeStorageRepository storage;
  late DiaryBloc diary;

  setUp(() {
    store = InMemoryDiaryStore();
    trips = FakeTripsRepository(store);
    waterbodies = FakeWaterbodiesRepository(store);
    storage = FakeStorageRepository();
    diary = DiaryBloc(
      trips: trips,
      waterbodies: waterbodies,
      gear: FakeGearRepository(store),
      userData: FakeUserDataRepository(store),
    );
  });

  tearDown(() => diary.close());

  Future<DiaryState> ready() {
    diary.add(DiaryStarted(_user));
    return diary.stream.firstWhere((s) => s.status == DiaryStatus.ready);
  }

  test('DiaryBloc seeds a new user and streams the collections', () async {
    final state = await ready();
    expect(state.trips, hasLength(DiarySeed.create().trips.length));
    expect(state.waterbodies.first.hasLocation, isTrue);
  });

  test('TripEditorBloc uploads a photo and creates a trip', () async {
    await ready();
    final editor = TripEditorBloc(trips: trips, storage: storage, uid: 'u1');
    editor.add(TripPhotoAdded(Uint8List.fromList([1, 2, 3]), 'perch.jpg'));
    final withPhoto = await editor.stream
        .firstWhere((s) => s is TripEditing && s.photoUrls.isNotEmpty);
    expect(withPhoto.photoUrls.single, contains('users/u1/trips/${editor.tripId}'));

    final now = DateTime(2026, 11, 1);
    editor.add(TripCreateRequested(Trip(
      id: '',
      title: 'Cloud trip',
      waterbodyId: 'w1',
      date: now,
      durationHours: 3,
      weather: const Weather(),
      createdAt: now,
      modifiedAt: now,
    )));
    expect(await editor.stream.firstWhere((s) => s is! TripSaving),
        isA<TripSaveSuccess>());
    final state = await diary.stream
        .firstWhere((s) => s.tripById(editor.tripId) != null);
    expect(state.tripById(editor.tripId)!.photoUrls, withPhoto.photoUrls);
    await editor.close();
  });

  test('TripEditorBloc reports an update error', () async {
    final editor = TripEditorBloc(trips: trips, storage: storage, uid: 'u1');
    final now = DateTime(2026, 11, 1);
    editor.add(TripUpdateRequested(Trip(
      id: 'missing',
      title: 'x',
      waterbodyId: 'w1',
      date: now,
      durationHours: 1,
      weather: const Weather(),
      createdAt: now,
      modifiedAt: now,
    )));
    final state = await editor.stream.firstWhere((s) => s is TripSaveError);
    expect((state as TripSaveError).message, 'Trip not found.');
    await editor.close();
  });

  test('WaterbodyEditorBloc uploads a cover and saves the waterbody', () async {
    await ready();
    final editor = WaterbodyEditorBloc(
        waterbodies: waterbodies, storage: storage, uid: 'u1');
    editor.add(WaterbodyCoverPicked(Uint8List.fromList([7]), 'lake.png'));
    await editor.stream.firstWhere((s) => s.coverUrl != null);
    editor.add(WaterbodyCreateRequested(const Waterbody(
      id: '',
      name: 'Svitiaz',
      type: WaterbodyType.lake,
      region: 'Volyn region',
      latitude: 51.49,
      longitude: 23.85,
    )));
    final saved = await editor.stream
        .firstWhere((s) => s.status == WaterbodyEditorStatus.success);
    final state = await diary.stream
        .firstWhere((s) => s.waterbodyById(editor.waterbodyId) != null);
    expect(state.waterbodyById(editor.waterbodyId)!.photoUrl, saved.coverUrl);
    await editor.close();
  });

  test('waterbody used in trips cannot be deleted', () async {
    await ready();
    diary.add(WaterbodyDeleted('w1'));
    final state =
        await diary.stream.firstWhere((s) => s.operationStatus == OperationStatus.failure);
    expect(state.message, contains('used in trips'));
  });

  test('deleting gear removes it from trips', () async {
    await ready();
    diary.add(GearDeleted('g1'));
    final state = await diary.stream
        .firstWhere((s) => s.gearById('g1') == null && s.status == DiaryStatus.ready);
    expect(state.tripsWithGear('g1'), isEmpty);
  });

  test('Open-Meteo response is parsed for the trip hour', () async {
    final client = MockClient((request) async {
      expect(request.url.host, 'api.open-meteo.com');
      expect(request.url.queryParameters['wind_speed_unit'], 'ms');
      return http.Response(
        jsonEncode({
          'hourly': {
            'time': List.generate(24, (h) => '2026-11-10T${'$h'.padLeft(2, '0')}:00'),
            'temperature_2m': List.generate(24, (h) => 5.0 + h / 2),
            'wind_speed_10m': List.generate(24, (_) => 3.2),
            'weather_code': List.generate(24, (h) => h == 7 ? 61 : 0),
            'pressure_msl': List.generate(24, (_) => 1013.4),
          },
        }),
        200,
      );
    });
    final repo = OpenMeteoWeatherRepository(client: client);
    final w = await repo.weatherAt(
        latitude: 49.8, longitude: 24, time: DateTime.now().copyWith(hour: 7));
    expect(w.condition, WeatherCondition.rainy);
    expect(w.temperatureC, 9);
    expect(w.windMs, 3);
    expect(w.pressureHpa, 1013);
  });

  test('TripEditorBloc uploads a trophy photo for a catch', () async {
    final editor = TripEditorBloc(trips: trips, storage: storage, uid: 'u1');
    editor.add(CatchPhotoReset(null));
    editor.add(CatchPhotoAdded(Uint8List.fromList([9]), 'pike.jpg'));
    final state = await editor.stream.firstWhere((s) => s.catchPhotoUrl != null);
    expect(state.catchPhotoUrl, contains('/trips/${editor.tripId}/catches/'));
    expect(state.isUploading, isFalse);
    await editor.close();
  });

  test('WeatherCubit requires waterbody coordinates', () async {
    final cubit = WeatherCubit(FakeWeatherRepository());
    await cubit.fetch(
        const Waterbody(id: 'x', name: 'x', type: WaterbodyType.pond, region: ''),
        DateTime.now());
    expect(cubit.state.status, WeatherStatus.failure);
    await cubit.fetch(DiarySeed.create().waterbodies.first, DateTime.now());
    expect(cubit.state.weather?.temperatureC, 9);
  });

  test('trip filters and sorting', () {
    final data = DiarySeed.create();
    String name(String id) => data.waterbodies.firstWhere((w) => w.id == id).name;
    const byLake = TripsFilterState(waterbodyId: 'w1');
    expect(byLake.apply(data.trips, TripSort.newest, name).map((t) => t.id),
        ['t1', 't6']);
    const search = TripsFilterState(query: 'pike');
    expect(search.apply(data.trips, TripSort.newest, name).single.id, 't5');
    const bySpecies = TripsFilterState(species: 'Perch');
    expect(bySpecies.apply(data.trips, TripSort.newest, name).map((t) => t.id),
        ['t1', 't5']);
    const byMonth = TripsFilterState(month: '2026-09');
    expect(byMonth.apply(data.trips, TripSort.newest, name), hasLength(3));
  });

  test('settings are saved to SharedPreferences', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final cubit = SettingsCubit(PrefsSettingsRepository(prefs));
    await cubit.setWeightUnit(WeightUnit.lb);
    final restored = SettingsCubit(PrefsSettingsRepository(prefs));
    await restored.load();
    expect(restored.state.weightUnit, WeightUnit.lb);
  });

  test('AuthFormBloc reports failed login and success', () async {
    final bloc = AuthFormBloc(FakeAuthRepository());
    bloc.add(LoginSubmitted(email: 'angler@example.com', password: 'wrong'));
    await bloc.stream.firstWhere((s) => s.status == AuthFormStatus.failure);
    bloc.add(LoginSubmitted(email: 'angler@example.com', password: 'Fishing123'));
    await bloc.stream.firstWhere((s) => s.status == AuthFormStatus.success);
    await bloc.close();
  });
}

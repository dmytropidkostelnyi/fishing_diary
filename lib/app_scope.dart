import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'features/auth/bloc/auth_bloc.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/diary/bloc/diary_bloc.dart';
import 'features/diary/bloc/settings_cubit.dart';
import 'features/diary/bloc/trips_filter_cubit.dart';
import 'features/diary/data/gear_repository.dart';
import 'features/diary/data/settings_repository.dart';
import 'features/diary/data/storage_repository.dart';
import 'features/diary/data/trips_repository.dart';
import 'features/diary/data/user_data_repository.dart';
import 'features/diary/data/waterbodies_repository.dart';
import 'features/diary/data/weather_repository.dart';
import 'features/profile/bloc/profile_bloc.dart';

/// Набір репозиторіїв застосунку (Firebase, Storage, REST API, локальні).
class AppRepositories {
  final AuthRepository auth;
  final TripsRepository trips;
  final WaterbodiesRepository waterbodies;
  final GearRepository gear;
  final UserDataRepository userData;
  final StorageRepository storage;
  final WeatherRepository weather;
  final SettingsRepository settings;

  const AppRepositories({
    required this.auth,
    required this.trips,
    required this.waterbodies,
    required this.gear,
    required this.userData,
    required this.storage,
    required this.weather,
    required this.settings,
  });
}

/// Надає репозиторії та BLoC усьому дереву віджетів.
/// Розміщений вище MaterialApp, тож доступний на всіх маршрутах.
class AppScope extends StatelessWidget {
  final AppRepositories repositories;
  final Widget child;

  const AppScope({super.key, required this.repositories, required this.child});

  @override
  Widget build(BuildContext context) {
    final r = repositories;
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(value: r.auth),
        RepositoryProvider<TripsRepository>.value(value: r.trips),
        RepositoryProvider<WaterbodiesRepository>.value(value: r.waterbodies),
        RepositoryProvider<GearRepository>.value(value: r.gear),
        RepositoryProvider<StorageRepository>.value(value: r.storage),
        RepositoryProvider<WeatherRepository>.value(value: r.weather),
        RepositoryProvider<SettingsRepository>.value(value: r.settings),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AuthBloc(r.auth)..add(AuthStarted())),
          BlocProvider(
              create: (_) => ProfileBloc(r.auth, r.storage)..add(ProfileStarted())),
          BlocProvider(
            create: (_) => DiaryBloc(
              trips: r.trips,
              waterbodies: r.waterbodies,
              gear: r.gear,
              userData: r.userData,
            ),
          ),
          BlocProvider(create: (_) => SettingsCubit(r.settings)..load()),
          BlocProvider(create: (_) => TripsFilterCubit()),
        ],
        // Дані щоденника завантажуються для того користувача, який увійшов.
        child: BlocListener<AuthBloc, AuthState>(
          listenWhen: (previous, current) => previous.user?.id != current.user?.id,
          listener: (context, state) {
            final diary = context.read<DiaryBloc>();
            final user = state.user;
            if (user != null) {
              diary.add(DiaryStarted(user));
            } else {
              diary.add(DiaryCleared());
              context.read<TripsFilterCubit>().reset();
            }
          },
          child: child,
        ),
      ),
    );
  }
}

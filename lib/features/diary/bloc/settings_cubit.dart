import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/settings_repository.dart';

/// Налаштування застосунку (одиниці ваги, сортування, вигляд списку).
/// Кожна зміна одразу зберігається на пристрої.
class SettingsCubit extends Cubit<AppSettings> {
  final SettingsRepository _repository;

  SettingsCubit(this._repository) : super(const AppSettings());

  Future<void> load() async {
    final settings = await _repository.load();
    if (!isClosed) emit(settings);
  }

  Future<void> setWeightUnit(WeightUnit unit) =>
      _update(state.copyWith(weightUnit: unit));

  Future<void> setTripSort(TripSort sort) =>
      _update(state.copyWith(tripSort: sort));

  Future<void> toggleWaterbodiesView() =>
      _update(state.copyWith(waterbodiesGrid: !state.waterbodiesGrid));

  Future<void> _update(AppSettings settings) async {
    emit(settings);
    await _repository.save(settings);
  }
}

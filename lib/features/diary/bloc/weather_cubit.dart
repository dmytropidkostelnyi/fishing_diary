import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/diary_failure.dart';
import '../data/weather_repository.dart';
import '../models/diary_models.dart';

enum WeatherStatus { idle, loading, loaded, failure }

class WeatherState {
  final WeatherStatus status;
  final Weather? weather;
  final String? message;

  const WeatherState({this.status = WeatherStatus.idle, this.weather, this.message});
}

/// Отримання погоди з Open-Meteo для форми виїзду.
class WeatherCubit extends Cubit<WeatherState> {
  WeatherCubit(this._repository) : super(const WeatherState());

  final WeatherRepository _repository;

  Future<void> fetch(Waterbody waterbody, DateTime time) async {
    if (state.status == WeatherStatus.loading) return;
    if (!waterbody.hasLocation) {
      emit(const WeatherState(
          status: WeatherStatus.failure,
          message: 'Add coordinates to this waterbody first.'));
      return;
    }
    emit(const WeatherState(status: WeatherStatus.loading));
    try {
      final weather = await _repository.weatherAt(
        latitude: waterbody.latitude!,
        longitude: waterbody.longitude!,
        time: time,
      );
      emit(WeatherState(status: WeatherStatus.loaded, weather: weather));
    } on DiaryFailure catch (e) {
      emit(WeatherState(status: WeatherStatus.failure, message: e.message));
    }
  }
}

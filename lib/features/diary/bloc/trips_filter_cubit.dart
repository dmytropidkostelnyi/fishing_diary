import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/settings_repository.dart';
import '../models/diary_models.dart';

/// Пошук і фільтри журналу виїздів.
class TripsFilterState {
  final String query;
  final String? waterbodyId;
  final WeatherCondition? weather;
  final bool onlyWithCatch;

  /// Вид риби, яка є в улові.
  final String? species;

  /// Місяць виїзду у форматі «yyyy-MM».
  final String? month;

  const TripsFilterState({
    this.query = '',
    this.waterbodyId,
    this.weather,
    this.onlyWithCatch = false,
    this.species,
    this.month,
  });

  bool get hasFilters =>
      query.isNotEmpty ||
      waterbodyId != null ||
      weather != null ||
      onlyWithCatch ||
      species != null ||
      month != null;

  static String monthKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}';

  /// Застосовує пошук, фільтри та сортування до списку виїздів.
  List<Trip> apply(
    List<Trip> trips,
    TripSort sort,
    String Function(String waterbodyId) waterbodyName,
  ) {
    final text = query.trim().toLowerCase();
    final result = trips.where((trip) {
      final matchesText =
          text.isEmpty ||
          trip.title.toLowerCase().contains(text) ||
          waterbodyName(trip.waterbodyId).toLowerCase().contains(text) ||
          trip.catches.any((c) => c.species.toLowerCase().contains(text));
      return matchesText &&
          (waterbodyId == null || trip.waterbodyId == waterbodyId) &&
          (weather == null || trip.weather.condition == weather) &&
          (!onlyWithCatch || trip.fishCount > 0) &&
          (species == null || trip.catches.any((c) => c.species == species)) &&
          (month == null || monthKey(trip.date) == month);
    }).toList();

    switch (sort) {
      case TripSort.newest:
        result.sort((a, b) => b.date.compareTo(a.date));
      case TripSort.oldest:
        result.sort((a, b) => a.date.compareTo(b.date));
      case TripSort.heaviestCatch:
        result.sort((a, b) => b.totalWeightKg.compareTo(a.totalWeightKg));
      case TripSort.bestRating:
        result.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return result;
  }
}

/// Спрощений варіант BLoC без подій: зберігає умови фільтрування,
/// щоб вони не скидались при перемиканні вкладок.
class TripsFilterCubit extends Cubit<TripsFilterState> {
  TripsFilterCubit() : super(const TripsFilterState());

  void setQuery(String value) => emit(_copy(query: value));
  void setWaterbody(String? value) => emit(_copy(waterbodyId: value));
  void setWeather(WeatherCondition? value) => emit(_copy(weather: value));
  void setOnlyWithCatch(bool value) => emit(_copy(onlyWithCatch: value));
  void setSpecies(String? value) => emit(_copy(species: value));
  void setMonth(String? value) => emit(_copy(month: value));
  void reset() => emit(const TripsFilterState());

  // Значення фільтрів можуть бути null, тому null означає «скинути»,
  // а незмінне поле позначається окремим маркером.
  static const Object _keep = Object();

  TripsFilterState _copy({
    String? query,
    Object? waterbodyId = _keep,
    Object? weather = _keep,
    bool? onlyWithCatch,
    Object? species = _keep,
    Object? month = _keep,
  }) => TripsFilterState(
    query: query ?? state.query,
    waterbodyId: identical(waterbodyId, _keep)
        ? state.waterbodyId
        : waterbodyId as String?,
    weather: identical(weather, _keep)
        ? state.weather
        : weather as WeatherCondition?,
    onlyWithCatch: onlyWithCatch ?? state.onlyWithCatch,
    species: identical(species, _keep) ? state.species : species as String?,
    month: identical(month, _keep) ? state.month : month as String?,
  );
}

import 'package:shared_preferences/shared_preferences.dart';

/// Порядок сортування журналу виїздів.
enum TripSort { newest, oldest, heaviestCatch, bestRating }

/// Одиниці відображення ваги улову.
enum WeightUnit { kg, lb }

/// Налаштування застосунку, що зберігаються на пристрої між сеансами.
class AppSettings {
  final WeightUnit weightUnit;
  final TripSort tripSort;
  final bool waterbodiesGrid;

  const AppSettings({
    this.weightUnit = WeightUnit.kg,
    this.tripSort = TripSort.newest,
    this.waterbodiesGrid = true,
  });

  AppSettings copyWith({
    WeightUnit? weightUnit,
    TripSort? tripSort,
    bool? waterbodiesGrid,
  }) =>
      AppSettings(
        weightUnit: weightUnit ?? this.weightUnit,
        tripSort: tripSort ?? this.tripSort,
        waterbodiesGrid: waterbodiesGrid ?? this.waterbodiesGrid,
      );
}

abstract interface class SettingsRepository {
  Future<AppSettings> load();
  Future<void> save(AppSettings settings);
}

class PrefsSettingsRepository implements SettingsRepository {
  PrefsSettingsRepository(this._prefs);

  static const _unitKey = 'settings.weightUnit';
  static const _sortKey = 'settings.tripSort';
  static const _gridKey = 'settings.waterbodiesGrid';

  final SharedPreferences _prefs;

  @override
  Future<AppSettings> load() async {
    return AppSettings(
      weightUnit: WeightUnit.values.asNameMap()[_prefs.getString(_unitKey)] ??
          WeightUnit.kg,
      tripSort: TripSort.values.asNameMap()[_prefs.getString(_sortKey)] ??
          TripSort.newest,
      waterbodiesGrid: _prefs.getBool(_gridKey) ?? true,
    );
  }

  @override
  Future<void> save(AppSettings settings) async {
    await _prefs.setString(_unitKey, settings.weightUnit.name);
    await _prefs.setString(_sortKey, settings.tripSort.name);
    await _prefs.setBool(_gridKey, settings.waterbodiesGrid);
  }
}

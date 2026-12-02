// Моделі даних щоденника риболовлі: водойми, снасті, виїзди та улов.
// Методи toMap/fromMap використовуються для документів Cloud Firestore:
// id документа не входить у поля, а дати зберігаються як Timestamp.
import 'package:cloud_firestore/cloud_firestore.dart';

enum WaterbodyType { lake, river, pond, reservoir, paid, sea }

extension WaterbodyTypeX on WaterbodyType {
  String get label => switch (this) {
        WaterbodyType.lake => 'Lake',
        WaterbodyType.river => 'River',
        WaterbodyType.pond => 'Pond',
        WaterbodyType.reservoir => 'Reservoir',
        WaterbodyType.paid => 'Paid water',
        WaterbodyType.sea => 'Sea',
      };
}

enum GearType { rod, reel, lure, line, bait, other }

extension GearTypeX on GearType {
  String get label => switch (this) {
        GearType.rod => 'Rod',
        GearType.reel => 'Reel',
        GearType.lure => 'Lure',
        GearType.line => 'Line',
        GearType.bait => 'Bait',
        GearType.other => 'Other',
      };
}

enum WeatherCondition { sunny, cloudy, rainy, windy, foggy, snowy }

extension WeatherConditionX on WeatherCondition {
  String get label => switch (this) {
        WeatherCondition.sunny => 'Sunny',
        WeatherCondition.cloudy => 'Cloudy',
        WeatherCondition.rainy => 'Rainy',
        WeatherCondition.windy => 'Windy',
        WeatherCondition.foggy => 'Foggy',
        WeatherCondition.snowy => 'Snowy',
      };
}

T _enumByName<T extends Enum>(List<T> values, Object? name, T fallback) =>
    values.asNameMap()[name] ?? fallback;

/// Firestore повертає Timestamp, тести та старі дані — рядок ISO 8601.
DateTime _date(Object? value) => switch (value) {
      Timestamp t => t.toDate(),
      DateTime d => d,
      String s => DateTime.parse(s),
      _ => DateTime.fromMillisecondsSinceEpoch(0),
    };

double? _double(Object? v) => (v as num?)?.toDouble();

/// Водойма, на якій користувач рибалить.
class Waterbody {
  final String id;
  final String name;
  final WaterbodyType type;
  final String region;
  final String? description;

  /// Посилання на обкладинку у хмарному сховищі (Firebase Storage).
  final String? photoUrl;

  /// Координати потрібні для запиту погоди до Open-Meteo API.
  final double? latitude;
  final double? longitude;

  const Waterbody({
    required this.id,
    required this.name,
    required this.type,
    required this.region,
    this.description,
    this.photoUrl,
    this.latitude,
    this.longitude,
  });

  bool get hasLocation => latitude != null && longitude != null;

  Waterbody copyWith({
    String? id,
    String? name,
    WaterbodyType? type,
    String? region,
    String? description,
    String? photoUrl,
    double? latitude,
    double? longitude,
  }) =>
      Waterbody(
        id: id ?? this.id,
        name: name ?? this.name,
        type: type ?? this.type,
        region: region ?? this.region,
        description: description ?? this.description,
        photoUrl: photoUrl ?? this.photoUrl,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'type': type.name,
        'region': region,
        'description': description,
        'photoUrl': photoUrl,
        'latitude': latitude,
        'longitude': longitude,
      };

  factory Waterbody.fromMap(String id, Map<String, dynamic> map) => Waterbody(
        id: id,
        name: map['name'] as String? ?? '',
        type: _enumByName(WaterbodyType.values, map['type'], WaterbodyType.lake),
        region: map['region'] as String? ?? '',
        description: map['description'] as String?,
        photoUrl: map['photoUrl'] as String?,
        latitude: _double(map['latitude']),
        longitude: _double(map['longitude']),
      );
}

/// Одиниця спорядження (вудилище, котушка, приманка тощо).
class Gear {
  final String id;
  final String name;
  final GearType type;
  final String? notes;

  const Gear({
    required this.id,
    required this.name,
    required this.type,
    this.notes,
  });

  Gear copyWith({String? id, String? name, GearType? type, String? notes}) =>
      Gear(
        id: id ?? this.id,
        name: name ?? this.name,
        type: type ?? this.type,
        notes: notes ?? this.notes,
      );

  Map<String, dynamic> toMap() =>
      {'name': name, 'type': type.name, 'notes': notes};

  factory Gear.fromMap(String id, Map<String, dynamic> map) => Gear(
        id: id,
        name: map['name'] as String? ?? '',
        type: _enumByName(GearType.values, map['type'], GearType.other),
        notes: map['notes'] as String?,
      );
}

/// Запис про улов у межах одного виїзду.
class Catch {
  final String species;
  final double weightKg;
  final double? lengthCm;
  final int count;
  final bool released;

  /// Приманка / насадка, на яку клюнуло.
  final String? bait;

  /// Фото трофея у хмарному сховищі.
  final String? photoUrl;

  const Catch({
    required this.species,
    required this.weightKg,
    this.lengthCm,
    this.count = 1,
    this.released = false,
    this.bait,
    this.photoUrl,
  });

  double get totalWeightKg => weightKg * count;

  Map<String, dynamic> toMap() => {
        'species': species,
        'weightKg': weightKg,
        'lengthCm': lengthCm,
        'count': count,
        'released': released,
        'bait': bait,
        'photoUrl': photoUrl,
      };

  factory Catch.fromMap(Map<String, dynamic> map) => Catch(
        species: map['species'] as String? ?? '',
        weightKg: _double(map['weightKg']) ?? 0,
        lengthCm: _double(map['lengthCm']),
        count: (map['count'] as num?)?.toInt() ?? 1,
        released: map['released'] as bool? ?? false,
        bait: map['bait'] as String?,
        photoUrl: map['photoUrl'] as String?,
      );
}

/// Погодні умови під час виїзду.
class Weather {
  final WeatherCondition condition;
  final int temperatureC;
  final int windMs;

  /// Атмосферний тиск, гПа.
  final int? pressureHpa;

  const Weather({
    this.condition = WeatherCondition.sunny,
    this.temperatureC = 15,
    this.windMs = 2,
    this.pressureHpa,
  });

  Map<String, dynamic> toMap() => {
        'condition': condition.name,
        'temperatureC': temperatureC,
        'windMs': windMs,
        'pressureHpa': pressureHpa,
      };

  factory Weather.fromMap(Map<String, dynamic> map) => Weather(
        condition: _enumByName(
            WeatherCondition.values, map['condition'], WeatherCondition.sunny),
        temperatureC: (map['temperatureC'] as num?)?.round() ?? 15,
        windMs: (map['windMs'] as num?)?.round() ?? 0,
        pressureHpa: (map['pressureHpa'] as num?)?.round(),
      );
}

/// Виїзд на риболовлю — головний об'єкт щоденника.
class Trip {
  final String id;
  final String title;
  final String waterbodyId;
  final DateTime date;
  final double durationHours;
  final Weather weather;
  final List<String> gearIds;
  final List<Catch> catches;

  /// Посилання на фото виїзду у Firebase Storage.
  final List<String> photoUrls;
  final String? notes;
  final int rating;
  final DateTime createdAt;
  final DateTime modifiedAt;

  const Trip({
    required this.id,
    required this.title,
    required this.waterbodyId,
    required this.date,
    required this.durationHours,
    required this.weather,
    required this.createdAt,
    required this.modifiedAt,
    this.gearIds = const [],
    this.catches = const [],
    this.photoUrls = const [],
    this.notes,
    this.rating = 3,
  });

  int get fishCount => catches.fold(0, (acc, c) => acc + c.count);

  double get totalWeightKg =>
      catches.fold(0.0, (acc, c) => acc + c.totalWeightKg);

  Trip copyWith({
    String? id,
    String? title,
    String? waterbodyId,
    DateTime? date,
    double? durationHours,
    Weather? weather,
    List<String>? gearIds,
    List<Catch>? catches,
    List<String>? photoUrls,
    String? notes,
    int? rating,
    DateTime? createdAt,
    DateTime? modifiedAt,
  }) =>
      Trip(
        id: id ?? this.id,
        title: title ?? this.title,
        waterbodyId: waterbodyId ?? this.waterbodyId,
        date: date ?? this.date,
        durationHours: durationHours ?? this.durationHours,
        weather: weather ?? this.weather,
        gearIds: gearIds ?? this.gearIds,
        catches: catches ?? this.catches,
        photoUrls: photoUrls ?? this.photoUrls,
        notes: notes ?? this.notes,
        rating: rating ?? this.rating,
        createdAt: createdAt ?? this.createdAt,
        modifiedAt: modifiedAt ?? this.modifiedAt,
      );

  Map<String, dynamic> toMap() => {
        'title': title,
        'waterbodyId': waterbodyId,
        'date': date,
        'durationHours': durationHours,
        'weather': weather.toMap(),
        'gearIds': gearIds,
        'catches': catches.map((e) => e.toMap()).toList(),
        'photoUrls': photoUrls,
        // Денормалізовані поля для швидких запитів і сортування.
        'fishCount': fishCount,
        'totalWeightKg': totalWeightKg,
        'notes': notes,
        'rating': rating,
        'createdAt': createdAt,
        'modifiedAt': modifiedAt,
      };

  factory Trip.fromMap(String id, Map<String, dynamic> map) => Trip(
        id: id,
        title: map['title'] as String? ?? '',
        waterbodyId: map['waterbodyId'] as String? ?? '',
        date: _date(map['date']),
        durationHours: _double(map['durationHours']) ?? 0,
        weather: Weather.fromMap(
            (map['weather'] as Map?)?.cast<String, dynamic>() ?? const {}),
        gearIds: ((map['gearIds'] as List?) ?? const []).cast<String>(),
        catches: ((map['catches'] as List?) ?? const [])
            .map((e) => Catch.fromMap((e as Map).cast<String, dynamic>()))
            .toList(),
        photoUrls: ((map['photoUrls'] as List?) ?? const []).cast<String>(),
        notes: map['notes'] as String?,
        rating: (map['rating'] as num?)?.toInt() ?? 3,
        createdAt: _date(map['createdAt']),
        modifiedAt: _date(map['modifiedAt']),
      );
}

/// Усі дані щоденника одного користувача.
class DiaryData {
  final List<Trip> trips;
  final List<Waterbody> waterbodies;
  final List<Gear> gear;

  const DiaryData({
    this.trips = const [],
    this.waterbodies = const [],
    this.gear = const [],
  });
}

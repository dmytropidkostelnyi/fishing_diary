import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/diary_models.dart';
import 'diary_failure.dart';

/// Контракт отримання погоди для місця та часу виїзду.
abstract interface class WeatherRepository {
  Future<Weather> weatherAt({
    required double latitude,
    required double longitude,
    required DateTime time,
  });
}

/// REST-клієнт Open-Meteo (https://open-meteo.com) — безкоштовний, без ключа.
/// Для дат старших за 90 днів використовується архівний API.
class OpenMeteoWeatherRepository implements WeatherRepository {
  OpenMeteoWeatherRepository({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<Weather> weatherAt({
    required double latitude,
    required double longitude,
    required DateTime time,
  }) async {
    final day = time.toIso8601String().substring(0, 10);
    final archive = DateTime.now().difference(time).inDays > 90;
    final uri = Uri.https(
      archive ? 'archive-api.open-meteo.com' : 'api.open-meteo.com',
      archive ? '/v1/archive' : '/v1/forecast',
      {
        'latitude': '$latitude',
        'longitude': '$longitude',
        'hourly': 'temperature_2m,wind_speed_10m,weather_code,pressure_msl',
        'wind_speed_unit': 'ms',
        'timezone': 'auto',
        'start_date': day,
        'end_date': day,
      },
    );

    final http.Response response;
    try {
      response = await _client.get(uri).timeout(const Duration(seconds: 10));
    } on Exception {
      throw const DiaryFailure('Weather service is unavailable. Try again later.');
    }
    if (response.statusCode != 200) {
      throw DiaryFailure('Weather service error (${response.statusCode}).');
    }
    return parse(jsonDecode(response.body) as Map<String, dynamic>, time.hour);
  }

  /// Вибирає з погодинного прогнозу значення для години виїзду.
  static Weather parse(Map<String, dynamic> json, int hour) {
    final hourly = json['hourly'] as Map<String, dynamic>?;
    final temps = hourly?['temperature_2m'] as List?;
    if (temps == null || temps.isEmpty) {
      throw const DiaryFailure('No weather data for this date.');
    }
    final i = hour.clamp(0, temps.length - 1);
    final temp = (temps[i] as num?)?.round() ?? 0;
    final wind = ((hourly!['wind_speed_10m'] as List)[i] as num?)?.round() ?? 0;
    final code = ((hourly['weather_code'] as List)[i] as num?)?.toInt() ?? 0;
    final pressure = (hourly['pressure_msl'] as List?)?[i] as num?;
    return Weather(
      condition: conditionFromWmo(code, wind),
      temperatureC: temp,
      windMs: wind,
      pressureHpa: pressure?.round(),
    );
  }

  /// Перетворює код погоди WMO на умови, що використовуються в щоденнику.
  static WeatherCondition conditionFromWmo(int code, int windMs) {
    if (windMs >= 8) return WeatherCondition.windy;
    return switch (code) {
      0 || 1 => WeatherCondition.sunny,
      2 || 3 => WeatherCondition.cloudy,
      45 || 48 => WeatherCondition.foggy,
      >= 71 && <= 77 || 85 || 86 => WeatherCondition.snowy,
      >= 51 && <= 67 || >= 80 && <= 82 || >= 95 => WeatherCondition.rainy,
      _ => WeatherCondition.cloudy,
    };
  }
}

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/forecast.dart';

class WeatherException implements Exception {
  const WeatherException(this.message);
  final String message;

  @override
  String toString() => 'WeatherException: $message';
}

/// Météo et qualité de l'air sur Open-Meteo (gratuit, sans clé, sans compte).
class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _hourly = [
    'temperature_2m',
    'apparent_temperature',
    'precipitation',
    'precipitation_probability',
    'weather_code',
    'wind_speed_10m',
    'wind_gusts_10m',
    'wind_direction_10m',
    'is_day',
  ];

  /// 7 jours de prévision, plus la veille pour savoir s'il a plu.
  Future<Map<String, dynamic>> fetchRaw(double lat, double lon) =>
      _get('api.open-meteo.com', '/v1/forecast', {
        'latitude': lat.toStringAsFixed(4),
        'longitude': lon.toStringAsFixed(4),
        'hourly': _hourly.join(','),
        'daily': 'sunset',
        'timezone': 'auto',
        'past_days': '1',
        'forecast_days': '7',
        'wind_speed_unit': 'kmh',
      });

  /// Indice européen de qualité de l'air et pollens.
  Future<Map<String, dynamic>> fetchAir(double lat, double lon) =>
      _get('air-quality-api.open-meteo.com', '/v1/air-quality', {
        'latitude': lat.toStringAsFixed(4),
        'longitude': lon.toStringAsFixed(4),
        'hourly': [
          'european_aqi',
          for (final p in Pollen.values) p.apiKey,
        ].join(','),
        'timezone': 'auto',
        'forecast_days': '7',
      });

  Future<Map<String, dynamic>> _get(
      String host, String path, Map<String, String> query) async {
    final res = await _client
        .get(Uri.https(host, path, query))
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw WeatherException('$host a répondu ${res.statusCode}');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }
}

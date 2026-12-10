import 'package:ca_roule/models/forecast.dart';

/// Construit une réponse Open-Meteo de 48 h (à partir du [start], minuit),
/// avec des conditions identiques sauf pour les heures surchargées.
Map<String, dynamic> openMeteoJson({
  required DateTime start,
  double temp = 16,
  double wind = 8,
  double gusts = 15,
  double rain = 0,
  int rainChance = 0,
  int code = 1,
  Map<int, Map<String, num>> overrides = const {},
}) {
  final keys = <String, List<num>>{
    'temperature_2m': [],
    'apparent_temperature': [],
    'precipitation': [],
    'precipitation_probability': [],
    'weather_code': [],
    'wind_speed_10m': [],
    'wind_gusts_10m': [],
    'wind_direction_10m': [],
    'is_day': [],
  };
  final times = <String>[];
  for (var i = 0; i < 48; i++) {
    final t = start.add(Duration(hours: i));
    times.add('${t.toIso8601String().substring(0, 13)}:00');
    final o = overrides[i] ?? const {};
    keys['temperature_2m']!.add(o['temperature_2m'] ?? temp);
    keys['apparent_temperature']!.add(o['apparent_temperature'] ?? temp);
    keys['precipitation']!.add(o['precipitation'] ?? rain);
    keys['precipitation_probability']!
        .add(o['precipitation_probability'] ?? rainChance);
    keys['weather_code']!.add(o['weather_code'] ?? code);
    keys['wind_speed_10m']!.add(o['wind_speed_10m'] ?? wind);
    keys['wind_gusts_10m']!.add(o['wind_gusts_10m'] ?? gusts);
    keys['wind_direction_10m']!.add(o['wind_direction_10m'] ?? 290);
    final hour = t.hour;
    keys['is_day']!.add(o['is_day'] ?? (hour >= 8 && hour < 18 ? 1 : 0));
  }
  return {
    'hourly': {'time': times, ...keys},
  };
}

Forecast forecastFrom(Map<String, dynamic> json) =>
    Forecast.fromOpenMeteo(json, fetchedAt: DateTime(2026, 12, 10, 7));

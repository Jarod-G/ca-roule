import 'package:go_velo/models/forecast.dart';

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
  String? sunset = '17:15',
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
  String date(DateTime d) => d.toIso8601String().substring(0, 10);
  return {
    'hourly': {'time': times, ...keys},
    if (sunset != null)
      'daily': {
        'time': [date(start), date(start.add(const Duration(days: 1)))],
        'sunset': [
          '${date(start)}T$sunset',
          '${date(start.add(const Duration(days: 1)))}T$sunset',
        ],
      },
  };
}

/// Réponse de l'API qualité de l'air : même indice et pollen à chaque heure.
Map<String, dynamic> airJson({
  required DateTime start,
  int aqi = 15,
  Map<String, num> pollen = const {},
}) {
  final times = [
    for (var i = 0; i < 48; i++)
      '${start.add(Duration(hours: i)).toIso8601String().substring(0, 13)}:00',
  ];
  return {
    'hourly': {
      'time': times,
      'european_aqi': [for (final _ in times) aqi],
      for (final e in pollen.entries) e.key: [for (final _ in times) e.value],
    },
  };
}

Forecast forecastFrom(Map<String, dynamic> json, {Map<String, dynamic>? air}) =>
    Forecast.fromOpenMeteo(json,
        fetchedAt: DateTime(2026, 12, 10, 7), airJson: air);

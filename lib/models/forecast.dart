/// Prévision météo heure par heure, telle que renvoyée par Open-Meteo.
class HourForecast {
  const HourForecast({
    required this.time,
    required this.temperature,
    required this.apparentTemperature,
    required this.precipitation,
    required this.precipitationProbability,
    required this.weatherCode,
    required this.windSpeed,
    required this.windGusts,
    required this.windDirection,
    required this.isDay,
  });

  /// Heure locale du lieu (Open-Meteo avec `timezone=auto`).
  final DateTime time;

  /// °C
  final double temperature;

  /// °C
  final double apparentTemperature;

  /// mm sur l'heure
  final double precipitation;

  /// 0–100
  final int precipitationProbability;

  /// Code WMO
  final int weatherCode;

  /// km/h
  final double windSpeed;

  /// km/h
  final double windGusts;

  /// Degrés, d'où vient le vent
  final int windDirection;

  final bool isDay;
}

class Forecast {
  const Forecast({required this.hours, required this.fetchedAt});

  final List<HourForecast> hours;
  final DateTime fetchedAt;

  /// Heures d'une journée donnée (date locale).
  List<HourForecast> hoursOf(DateTime day) => hours
      .where((h) =>
          h.time.year == day.year &&
          h.time.month == day.month &&
          h.time.day == day.day)
      .toList();

  factory Forecast.fromOpenMeteo(Map<String, dynamic> json,
      {required DateTime fetchedAt}) {
    final hourly = json['hourly'] as Map<String, dynamic>;
    final times = (hourly['time'] as List).cast<String>();

    double d(String key, int i) {
      final list = hourly[key] as List?;
      final v = list == null ? null : list[i];
      return v == null ? 0 : (v as num).toDouble();
    }

    int n(String key, int i) => d(key, i).round();

    final hours = <HourForecast>[
      for (var i = 0; i < times.length; i++)
        HourForecast(
          time: DateTime.parse(times[i]),
          temperature: d('temperature_2m', i),
          apparentTemperature: d('apparent_temperature', i),
          precipitation: d('precipitation', i),
          precipitationProbability: n('precipitation_probability', i),
          weatherCode: n('weather_code', i),
          windSpeed: d('wind_speed_10m', i),
          windGusts: d('wind_gusts_10m', i),
          windDirection: n('wind_direction_10m', i),
          isDay: n('is_day', i) == 1,
        ),
    ];
    return Forecast(hours: hours, fetchedAt: fetchedAt);
  }
}

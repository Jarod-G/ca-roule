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

/// Pollens suivis par Open-Meteo (Europe, en saison), en grains/m³.
enum Pollen {
  alder('aulne', moderate: 30, high: 100),
  birch('bouleau', moderate: 30, high: 100),
  grass('graminées', moderate: 20, high: 50),
  mugwort('armoise', moderate: 10, high: 30),
  olive('olivier', moderate: 30, high: 100),
  ragweed('ambroisie', moderate: 10, high: 30);

  const Pollen(this.label, {required this.moderate, required this.high});
  final String label;
  final double moderate;
  final double high;

  String get apiKey => '${name}_pollen';
}

/// Qualité de l'air sur une heure.
class AirHour {
  const AirHour({this.aqi, this.pollen = const {}});

  /// Indice européen : 0–20 bon, 20–40 correct, 40–60 moyen, 60–80 dégradé…
  final int? aqi;
  final Map<Pollen, double> pollen;
}

class Forecast {
  Forecast({
    required this.hours,
    required this.fetchedAt,
    this.sunsets = const {},
    this.air = const {},
  });

  final List<HourForecast> hours;
  final DateTime fetchedAt;

  /// Coucher du soleil, par jour (minuit local).
  final Map<DateTime, DateTime> sunsets;

  /// Qualité de l'air, par heure.
  final Map<DateTime, AirHour> air;

  late final Map<DateTime, int> _index = {
    for (var i = 0; i < hours.length; i++) hours[i].time: i,
  };

  /// Heures d'une journée donnée (date locale).
  List<HourForecast> hoursOf(DateTime day) => hours
      .where((h) =>
          h.time.year == day.year &&
          h.time.month == day.month &&
          h.time.day == day.day)
      .toList();

  /// Pluie tombée (ou prévue) pendant les [span] heures avant [time], en mm.
  double rainBefore(DateTime time, {int span = 24}) {
    final i = _index[time];
    if (i == null) return 0;
    var total = 0.0;
    for (var j = i - 1; j >= 0 && j >= i - span; j--) {
      total += hours[j].precipitation;
    }
    return total;
  }

  DateTime? sunsetOf(DateTime day) =>
      sunsets[DateTime(day.year, day.month, day.day)];

  factory Forecast.fromOpenMeteo(
    Map<String, dynamic> json, {
    required DateTime fetchedAt,
    Map<String, dynamic>? airJson,
  }) {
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

    final sunsets = <DateTime, DateTime>{};
    final daily = json['daily'] as Map<String, dynamic>?;
    if (daily != null && daily['sunset'] is List) {
      for (final raw in (daily['sunset'] as List).whereType<String>()) {
        final t = DateTime.parse(raw);
        sunsets[DateTime(t.year, t.month, t.day)] = t;
      }
    }

    return Forecast(
      hours: hours,
      fetchedAt: fetchedAt,
      sunsets: sunsets,
      air: airJson == null ? const {} : _parseAir(airJson),
    );
  }

  static Map<DateTime, AirHour> _parseAir(Map<String, dynamic> json) {
    final hourly = json['hourly'] as Map<String, dynamic>?;
    if (hourly == null) return const {};
    final times = (hourly['time'] as List).cast<String>();
    num? v(String key, int i) {
      final list = hourly[key] as List?;
      return list == null || i >= list.length ? null : list[i] as num?;
    }

    return {
      for (var i = 0; i < times.length; i++)
        DateTime.parse(times[i]): AirHour(
          aqi: v('european_aqi', i)?.round(),
          pollen: {
            for (final p in Pollen.values)
              if (v(p.apiKey, i) != null) p: v(p.apiKey, i)!.toDouble(),
          },
        ),
    };
  }
}

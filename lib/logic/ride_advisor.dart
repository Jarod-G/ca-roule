import 'dart:math' as math;

import '../models/forecast.dart';
import '../models/ride_settings.dart';
import 'weather_codes.dart';

enum Verdict { go, maybe, no }

class HourScore {
  const HourScore(this.hour, this.score,
      {required this.rideable, required this.past});

  final HourForecast hour;

  /// 0 (impossible) à 100 (parfait).
  final int score;

  /// De jour, et pas déjà passée.
  final bool rideable;
  final bool past;
}

class RideWindow {
  const RideWindow(this.first, this.last, this.score);

  /// Index (inclusifs) dans [DayPlan.hours].
  final int first;
  final int last;
  final double score;

  int get length => last - first + 1;
}

/// Résumé des conditions sur le créneau retenu.
class Conditions {
  const Conditions({
    required this.tempMin,
    required this.tempMax,
    required this.feelsMin,
    required this.windMax,
    required this.gustMax,
    required this.windDirection,
    required this.rainTotal,
    required this.rainChanceMax,
    required this.weatherCode,
    this.wetGround = 0,
    this.aqiMax,
    this.pollen,
    this.pollenLevel = 0,
  });

  final double tempMin;
  final double tempMax;
  final double feelsMin;
  final double windMax;
  final double gustMax;
  final int windDirection;
  final double rainTotal;
  final int rainChanceMax;
  final int weatherCode;

  /// Pluie tombée dans les 24 h avant le départ, en mm.
  final double wetGround;

  /// Pire indice européen de qualité de l'air sur le créneau.
  final int? aqiMax;

  /// Pollen le plus présent, et son niveau : 0 faible, 1 moyen, 2 élevé.
  final Pollen? pollen;
  final int pollenLevel;

  factory Conditions.of(List<HourForecast> hours, Forecast forecast) {
    var worst = hours.first.weatherCode;
    for (final h in hours) {
      if (WeatherCodes.severity(h.weatherCode) >
          WeatherCodes.severity(worst)) {
        worst = h.weatherCode;
      }
    }
    final windiest = hours.reduce((a, b) => a.windSpeed >= b.windSpeed ? a : b);

    int? aqiMax;
    Pollen? pollen;
    var pollenLevel = 0;
    var pollenRatio = 0.0;
    for (final h in hours) {
      final air = forecast.air[h.time];
      if (air == null) continue;
      if (air.aqi != null) aqiMax = math.max(aqiMax ?? 0, air.aqi!);
      air.pollen.forEach((p, grains) {
        final ratio = grains / p.high;
        if (ratio > pollenRatio) {
          pollenRatio = ratio;
          pollen = p;
          pollenLevel = grains >= p.high ? 2 : (grains >= p.moderate ? 1 : 0);
        }
      });
    }

    return Conditions(
      tempMin: hours.map((h) => h.temperature).reduce(math.min),
      tempMax: hours.map((h) => h.temperature).reduce(math.max),
      feelsMin: hours.map((h) => h.apparentTemperature).reduce(math.min),
      windMax: windiest.windSpeed,
      gustMax: hours.map((h) => h.windGusts).reduce(math.max),
      windDirection: windiest.windDirection,
      rainTotal: hours.fold(0.0, (sum, h) => sum + h.precipitation),
      rainChanceMax:
          hours.map((h) => h.precipitationProbability).reduce(math.max),
      weatherCode: worst,
      wetGround: forecast.rainBefore(hours.first.time),
      aqiMax: aqiMax,
      pollen: pollenLevel > 0 ? pollen : null,
      pollenLevel: pollenLevel,
    );
  }
}

enum TipKind { outfit, wind, light, mud, pollen }

/// Un conseil pratique pour la sortie.
class Tip {
  const Tip(this.kind, this.text);
  final TipKind kind;
  final String text;
}

class DayPlan {
  const DayPlan({
    required this.day,
    required this.hours,
    required this.verdict,
    required this.window,
    required this.conditions,
    required this.reasons,
    this.tips = const [],
    this.sunset,
  });

  final DateTime day;

  /// Les heures affichées sur le profil (6 h → 21 h).
  final List<HourScore> hours;
  final Verdict verdict;

  /// Meilleur créneau encore possible, s'il y en a un.
  final RideWindow? window;

  /// Conditions sur le créneau, sinon sur le reste de la journée.
  final Conditions? conditions;

  /// Ce qui pose problème, du plus grave au moins grave.
  final List<String> reasons;

  /// Tenue, vent, éclairage… pour le créneau retenu.
  final List<Tip> tips;

  final DateTime? sunset;

  bool get hasRideableHours => hours.any((h) => h.rideable);

  DateTime? get windowStart =>
      window == null ? null : hours[window!.first].hour.time;

  DateTime? get windowEnd => window == null
      ? null
      : hours[window!.last].hour.time.add(const Duration(hours: 1));
}

class RideAdvisor {
  const RideAdvisor(this.settings);

  final RideSettings settings;

  static const firstHour = 6;
  static const lastHour = 21;
  static const goThreshold = 70;
  static const maybeThreshold = 45;

  /// Pluie des dernières 24 h à partir de laquelle le sol est détrempé.
  static const wetGroundMm = 5.0;

  double get _windLimit => switch (settings.bike) {
        Bike.road => settings.maxWind - 5,
        Bike.city => settings.maxWind + 5,
        Bike.gravel => settings.maxWind,
      };

  /// Note une heure de 0 à 100 selon tes réglages.
  ///
  /// [wetGround] : pluie des 24 h précédentes, en mm.
  int scoreHour(HourForecast h, {double wetGround = 0, AirHour? air}) {
    final c = h.weatherCode;
    if (WeatherCodes.isThunder(c) || WeatherCodes.isFreezing(c)) return 0;

    var score = 100.0;

    // Froid / chaud (ressenti).
    final feels = h.apparentTemperature;
    final minT = settings.minTemp;
    if (feels < minT) {
      score -= math.min(60, 20 + (minT - feels) * 8);
    } else if (feels < minT + 5) {
      score -= (minT + 5 - feels) * 2;
    }
    if (feels > 30) score -= math.min(60, (feels - 30) * 8);
    if (h.temperature <= 1) score -= 30; // verglas

    // Vent.
    final maxW = _windLimit;
    if (h.windSpeed > maxW) {
      score -= math.min(60, 15 + (h.windSpeed - maxW) * 4);
    } else if (h.windSpeed > maxW * 0.7) {
      score -= (h.windSpeed - maxW * 0.7) * 1.5;
    }
    final gustLimit = maxW + 20;
    if (h.windGusts > gustLimit) {
      score -= math.min(40, (h.windGusts - gustLimit) * 2);
    }

    // Pluie.
    final mm = h.precipitation;
    if (mm >= 0.1) {
      final drizzle = mm < 0.5;
      score -= (drizzle && settings.drizzleOk) ? 10 : 35;
      score -= math.min(40, mm * 15);
    }
    score -= h.precipitationProbability * 0.3;

    // Sol mouillé : la boue en gravel, la chaussée glissante sur route.
    final overWet = wetGround - 3;
    if (overWet > 0) {
      score -= switch (settings.bike) {
        Bike.gravel => math.min(25, overWet * 2.5),
        Bike.road => math.min(10, overWet),
        Bike.city => 0,
      };
    }

    // Air dégradé : on respire fort sur un vélo.
    final aqi = air?.aqi;
    if (aqi != null && aqi > 60) score -= math.min(40, (aqi - 60) * 1.5);

    if (WeatherCodes.isSnow(c)) score = math.min(score, 10);
    if (WeatherCodes.isFog(c)) score -= 15;

    return score.clamp(0, 100).round();
  }

  DayPlan plan(Forecast forecast, DateTime day, {required DateTime now}) {
    final all = forecast.hoursOf(day);
    final shown = all
        .where((h) => h.time.hour >= firstHour && h.time.hour <= lastHour)
        .toList();

    // On garde l'heure en cours si on est dans sa première moitié.
    final cutoff = DateTime(now.year, now.month, now.day, now.hour)
        .add(Duration(hours: now.minute < 30 ? 0 : 1));

    final hours = [
      for (final h in shown)
        HourScore(
          h,
          h.isDay
              ? scoreHour(h,
                  wetGround: forecast.rainBefore(h.time), air: forecast.air[h.time])
              : 0,
          past: h.time.isBefore(cutoff),
          rideable: h.isDay && !h.time.isBefore(cutoff),
        ),
    ];

    final window = _bestWindow(hours);

    final List<HourForecast> basis;
    if (window != null) {
      basis = [
        for (var i = window.first; i <= window.last; i++) hours[i].hour,
      ];
    } else {
      final remaining =
          hours.where((h) => h.rideable).map((h) => h.hour).toList();
      basis = remaining.isNotEmpty ? remaining : shown;
    }
    final conditions = basis.isEmpty ? null : Conditions.of(basis, forecast);

    final Verdict verdict;
    if (window == null || window.score < maybeThreshold) {
      verdict = Verdict.no;
    } else if (window.score < goThreshold) {
      verdict = Verdict.maybe;
    } else {
      verdict = Verdict.go;
    }

    final reasons = <String>[];
    if (!hours.any((h) => h.rideable)) {
      reasons.add('Plus assez de jour pour rouler.');
    } else if (window == null) {
      reasons.add('Pas de créneau de ${settings.minHours} h avant la nuit.');
    }
    if (conditions != null) reasons.addAll(_reasons(conditions));

    final sunset = forecast.sunsetOf(day);
    final windowEnd = window == null
        ? null
        : hours[window.last].hour.time.add(const Duration(hours: 1));

    return DayPlan(
      day: DateTime(day.year, day.month, day.day),
      hours: hours,
      verdict: verdict,
      window: window,
      conditions: conditions,
      reasons: reasons,
      tips: conditions == null || verdict == Verdict.no
          ? const []
          : _tips(conditions, sunset: sunset, windowEnd: windowEnd),
      sunset: sunset,
    );
  }

  RideWindow? _bestWindow(List<HourScore> hours) {
    final len = settings.minHours;
    RideWindow? best;
    for (var start = 0; start + len <= hours.length; start++) {
      final slice = hours.sublist(start, start + len);
      if (slice.any((h) => !h.rideable)) continue;
      final scores = slice.map((h) => h.score);
      final mean = scores.reduce((a, b) => a + b) / len;
      final worst = scores.reduce(math.min);
      final value = mean * 0.6 + worst * 0.4;
      if (best == null || value > best.score) {
        best = RideWindow(start, start + len - 1, value);
      }
    }
    if (best == null) return null;

    // On étend le créneau tant que les heures voisines restent bonnes.
    final floor = math.max(60, best.score - 10);
    var first = best.first;
    var last = best.last;
    while (first > 0 &&
        hours[first - 1].rideable &&
        hours[first - 1].score >= floor) {
      first--;
    }
    while (last < hours.length - 1 &&
        hours[last + 1].rideable &&
        hours[last + 1].score >= floor) {
      last++;
    }
    return RideWindow(first, last, best.score);
  }

  List<String> _reasons(Conditions c) {
    final out = <String>[];
    String n(double v) => v.round().toString();
    final code = c.weatherCode;

    if (WeatherCodes.isThunder(code)) out.add('Orages prévus.');
    if (WeatherCodes.isFreezing(code)) out.add('Pluie verglaçante.');
    if (WeatherCodes.isSnow(code)) out.add('Neige prévue.');
    if (c.tempMin <= 1) out.add('Risque de verglas, ${n(c.tempMin)}° au plus bas.');
    if (c.feelsMin < settings.minTemp) {
      out.add('Froid : ressenti ${n(c.feelsMin)}°.');
    }
    if (c.tempMax > 30) out.add('Chaleur : jusqu’à ${n(c.tempMax)}°.');
    if (c.windMax > _windLimit) {
      out.add('Vent fort : ${n(c.windMax)} km/h.');
    }
    if (c.gustMax > _windLimit + 20) {
      out.add('Rafales jusqu’à ${n(c.gustMax)} km/h.');
    }
    if (c.rainTotal >= 0.2) {
      out.add('Pluie : ${_mm(c.rainTotal)} mm.');
    } else if (c.rainChanceMax >= 50) {
      out.add('Risque d’averse : ${c.rainChanceMax} %.');
    }
    if (c.wetGround >= wetGroundMm && settings.bike != Bike.city) {
      out.add('Sol détrempé : ${_mm(c.wetGround)} mm ces dernières 24 h.');
    }
    if (c.aqiMax != null && c.aqiMax! > 60) {
      out.add('Air dégradé : indice ${c.aqiMax}.');
    }
    if (WeatherCodes.isFog(code)) out.add('Brouillard, sois visible.');
    return out;
  }

  List<Tip> _tips(Conditions c,
      {required DateTime? sunset, required DateTime? windowEnd}) {
    final tips = <Tip>[Tip(TipKind.outfit, outfitFor(c))];

    if (c.windMax >= 12) {
      tips.add(Tip(
        TipKind.wind,
        'Vent ${_from(c.windDirection)} : pars ${_towards(c.windDirection)}, '
        'face au vent, pour rentrer vent dans le dos.',
      ));
    }

    if (sunset != null &&
        windowEnd != null &&
        windowEnd.isAfter(sunset.subtract(const Duration(minutes: 45)))) {
      tips.add(Tip(
        TipKind.light,
        'Coucher du soleil à ${_clock(sunset)} : prends tes lumières.',
      ));
    }

    if (settings.bike == Bike.gravel && c.wetGround >= wetGroundMm) {
      tips.add(const Tip(
        TipKind.mud,
        'Chemins sûrement boueux : garde-boue et pneus à crampons.',
      ));
    }

    final p = c.pollen;
    if (p != null) {
      final level = c.pollenLevel >= 2 ? 'élevé' : 'moyen';
      tips.add(Tip(
        TipKind.pollen,
        'Pollen de ${p.label} $level : pense aux lunettes.',
      ));
    }
    return tips;
  }

  /// Tenue conseillée selon le ressenti et la pluie.
  static String outfitFor(Conditions c) {
    final feels = c.feelsMin;
    final String base;
    if (feels < 3) {
      base = 'Tenue d’hiver : collant long, veste chaude, gants épais et cache-cou.';
    } else if (feels < 8) {
      base = 'Collant long, maillot manches longues, coupe-vent et gants.';
    } else if (feels < 13) {
      base = 'Corsaire ou jambières, manches longues, coupe-vent dans la poche.';
    } else if (feels < 20) {
      base = 'Cuissard court et maillot manches courtes, manchettes au départ.';
    } else {
      base = 'Tenue légère, crème solaire et deux bidons.';
    }
    final wet = c.rainTotal >= 0.2 || c.rainChanceMax >= 30;
    return wet ? '$base Ajoute une veste imperméable.' : base;
  }

  static String _mm(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

  static String _clock(DateTime t) =>
      '${t.hour} h ${t.minute.toString().padLeft(2, '0')}';

  static const _dirs = [
    'nord',
    'nord-est',
    'est',
    'sud-est',
    'sud',
    'sud-ouest',
    'ouest',
    'nord-ouest',
  ];

  static String _dir(int degrees) =>
      _dirs[(((degrees % 360) + 22.5) ~/ 45) % 8];

  static String _from(int degrees) {
    final d = _dir(degrees);
    return d.startsWith('e') || d.startsWith('o') ? "d'$d" : 'du $d';
  }

  static String _towards(int degrees) {
    final d = _dir(degrees);
    return d.startsWith('e') || d.startsWith('o') ? "vers l'$d" : 'vers le $d';
  }
}

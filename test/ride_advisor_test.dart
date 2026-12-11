import 'package:go_velo/logic/ride_advisor.dart';
import 'package:go_velo/logic/weather_codes.dart';
import 'package:go_velo/models/forecast.dart';
import 'package:go_velo/models/ride_settings.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final day = DateTime(2026, 12, 10);
  final morning = DateTime(2026, 12, 10, 7);
  const advisor = RideAdvisor(RideSettings.defaults);

  HourForecast hour({
    double temp = 16,
    double feels = 16,
    double wind = 8,
    double gusts = 15,
    double rain = 0,
    int chance = 0,
    int code = 1,
  }) =>
      HourForecast(
        time: DateTime(2026, 12, 10, 12),
        temperature: temp,
        apparentTemperature: feels,
        precipitation: rain,
        precipitationProbability: chance,
        weatherCode: code,
        windSpeed: wind,
        windGusts: gusts,
        windDirection: 270,
        isDay: true,
      );

  group('scoreHour', () {
    test('une belle heure est parfaite', () {
      expect(advisor.scoreHour(hour()), 100);
    });

    test('orage ou pluie verglaçante : zéro', () {
      expect(advisor.scoreHour(hour(code: 95)), 0);
      expect(advisor.scoreHour(hour(code: 66)), 0);
    });

    test('le froid sous ton seuil fait chuter la note', () {
      expect(advisor.scoreHour(hour(temp: 2, feels: -1)),
          lessThan(RideAdvisor.maybeThreshold));
    });

    test('le vent au-dessus du seuil pénalise', () {
      final calm = advisor.scoreHour(hour(wind: 10));
      final windy = advisor.scoreHour(hour(wind: 35, gusts: 60));
      expect(windy, lessThan(calm));
      expect(windy, lessThan(RideAdvisor.goThreshold));
    });

    test('la bruine passe si tu l’acceptes', () {
      const tolerant =
          RideAdvisor(RideSettings(minTemp: 5, maxWind: 25, minHours: 2, drizzleOk: true));
      final drizzle = hour(rain: 0.2, chance: 40, code: 51);
      expect(tolerant.scoreHour(drizzle), greaterThan(advisor.scoreHour(drizzle)));
    });
  });

  group('plan', () {
    test('journée douce : verdict go avec un créneau', () {
      final f = forecastFrom(openMeteoJson(start: day));
      final plan = advisor.plan(f, day, now: morning);
      expect(plan.verdict, Verdict.go);
      expect(plan.window, isNotNull);
      expect(plan.windowStart!.hour, 8);
      expect(plan.windowEnd!.hour, 18);
      expect(plan.reasons, isEmpty);
    });

    test('pluie toute la journée : non, avec la raison', () {
      final f = forecastFrom(
          openMeteoJson(start: day, rain: 2, rainChance: 90, code: 63));
      final plan = advisor.plan(f, day, now: morning);
      expect(plan.verdict, Verdict.no);
      expect(plan.reasons.any((r) => r.startsWith('Pluie')), isTrue);
    });

    test('trouve l’éclaircie de l’après-midi', () {
      final rainyMorning = {
        for (var h = 8; h < 13; h++)
          h: {'precipitation': 3, 'precipitation_probability': 95, 'weather_code': 63},
      };
      final f = forecastFrom(openMeteoJson(start: day, overrides: rainyMorning));
      final plan = advisor.plan(f, day, now: morning);
      expect(plan.verdict, Verdict.go);
      expect(plan.windowStart!.hour, 13);
    });

    test('les heures passées ne comptent plus', () {
      final f = forecastFrom(openMeteoJson(start: day));
      final plan = advisor.plan(f, day, now: DateTime(2026, 12, 10, 17, 10));
      expect(plan.window, isNull);
      expect(plan.verdict, Verdict.no);
    });

    test('le soir, plus de jour du tout', () {
      final f = forecastFrom(openMeteoJson(start: day));
      final plan = advisor.plan(f, day, now: DateTime(2026, 12, 10, 20));
      expect(plan.hasRideableHours, isFalse);
      expect(plan.reasons.first, contains('Plus assez de jour'));
    });

    test('le profil couvre 6 h → 21 h', () {
      final f = forecastFrom(openMeteoJson(start: day));
      final plan = advisor.plan(f, day, now: morning);
      expect(plan.hours.first.hour.time.hour, 6);
      expect(plan.hours.last.hour.time.hour, 21);
    });
  });

  group('profils de vélo et sol mouillé', () {
    // 10,5 mm la nuit (0 h – 6 h), puis une journée sèche.
    final wetNight = {
      for (var h = 0; h < 7; h++) h: {'precipitation': 1.5, 'weather_code': 63},
    };

    test('en gravel, la boue fait baisser la note et le signale', () {
      final f = forecastFrom(openMeteoJson(start: day, overrides: wetNight));
      final plan = advisor.plan(f, day, now: morning);
      expect(plan.reasons, contains(startsWith('Sol détrempé')));
      expect(plan.tips.map((t) => t.kind), contains(TipKind.mud));
      expect(plan.hours.firstWhere((h) => h.hour.time.hour == 8).score,
          lessThan(100));
    });

    test('en ville, la boue ne compte pas', () {
      const city = RideAdvisor(RideSettings(
          minTemp: 5, maxWind: 25, minHours: 2, drizzleOk: false, bike: Bike.city));
      final f = forecastFrom(openMeteoJson(start: day, overrides: wetNight));
      final plan = city.plan(f, day, now: morning);
      expect(plan.reasons.where((r) => r.startsWith('Sol détrempé')), isEmpty);
      expect(plan.hours.firstWhere((h) => h.hour.time.hour == 8).score, 100);
    });

    test('sur route, le vent compte plus', () {
      const road = RideAdvisor(RideSettings(
          minTemp: 5, maxWind: 25, minHours: 2, drizzleOk: false, bike: Bike.road));
      final breezy = hour(wind: 22, gusts: 30);
      expect(road.scoreHour(breezy), lessThan(advisor.scoreHour(breezy)));
    });
  });

  group('conseils', () {
    test('vent : partir face au vent', () {
      final f = forecastFrom(openMeteoJson(start: day, wind: 15));
      final tip = advisor
          .plan(f, day, now: morning)
          .tips
          .firstWhere((t) => t.kind == TipKind.wind);
      expect(tip.text, contains("pars vers l'ouest"));
    });

    test('éclairage si le créneau finit près du coucher du soleil', () {
      final f = forecastFrom(openMeteoJson(start: day));
      final plan = advisor.plan(f, day, now: morning);
      expect(plan.sunset, DateTime(2026, 12, 10, 17, 15));
      expect(plan.tips.map((t) => t.kind), contains(TipKind.light));
    });

    test('tenue selon le ressenti', () {
      String outfit(double feels, {int chance = 0}) => RideAdvisor.outfitFor(
            Conditions(
              tempMin: feels,
              tempMax: feels,
              feelsMin: feels,
              windMax: 5,
              gustMax: 10,
              windDirection: 0,
              rainTotal: 0,
              rainChanceMax: chance,
              weatherCode: 1,
            ),
          );
      expect(outfit(0), startsWith('Tenue d’hiver'));
      expect(outfit(16), startsWith('Cuissard court'));
      expect(outfit(16, chance: 40), endsWith('veste imperméable.'));
    });
  });

  group('qualité de l’air et pollen', () {
    test('air dégradé : pénalité et raison', () {
      final f = forecastFrom(openMeteoJson(start: day),
          air: airJson(start: day, aqi: 85));
      final plan = advisor.plan(f, day, now: morning);
      expect(plan.conditions!.aqiMax, 85);
      expect(plan.reasons, contains('Air dégradé : indice 85.'));
      expect(plan.verdict, isNot(Verdict.go));
    });

    test('pollen élevé : conseil', () {
      final f = forecastFrom(openMeteoJson(start: day),
          air: airJson(start: day, pollen: {'grass_pollen': 80}));
      final plan = advisor.plan(f, day, now: morning);
      expect(plan.tips.map((t) => t.text),
          contains('Pollen de graminées élevé : pense aux lunettes.'));
    });
  });

  test('direction du vent en français', () {
    expect(windFrom(0), 'vent du nord');
    expect(windFrom(90), "vent d'est");
    expect(windFrom(135), 'vent du sud-est');
    expect(windFrom(280), "vent d'ouest");
  });
}

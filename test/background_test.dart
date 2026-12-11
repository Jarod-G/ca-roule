import 'package:flutter_test/flutter_test.dart';
import 'package:go_velo/background/home_widget_sync.dart';
import 'package:go_velo/background/ride_notification.dart';
import 'package:go_velo/logic/ride_advisor.dart';
import 'package:go_velo/models/ride_settings.dart';

import 'helpers.dart';

void main() {
  final day = DateTime(2026, 12, 10);
  const advisor = RideAdvisor(RideSettings.defaults);
  final morning = DateTime(2026, 12, 10, 9);

  group('notification', () {
    test('annonce le créneau quand on peut rouler', () {
      final plan =
          advisor.plan(forecastFrom(openMeteoJson(start: day)), day, now: morning);
      final message = rideNotificationFor(plan);
      expect(message, isNotNull);
      expect(message!.title, 'Go vélo : c’est le moment.');
      expect(message.body, contains('de 9 h à 18 h'));
    });

    test('se tait quand il pleut', () {
      final plan = advisor.plan(
          forecastFrom(
              openMeteoJson(start: day, rain: 2, rainChance: 90, code: 63)),
          day,
          now: morning);
      expect(rideNotificationFor(plan), isNull);
    });

    test('pas avant l’heure choisie, une fois par jour, et coupable', () {
      const s = RideSettings.defaults;
      expect(shouldNotify(DateTime(2026, 12, 10, 7), s, null), isFalse);
      expect(shouldNotify(DateTime(2026, 12, 10, 8), s, null), isTrue);
      expect(shouldNotify(DateTime(2026, 12, 10, 12), s, '2026-12-10'), isFalse);
      expect(shouldNotify(DateTime(2026, 12, 11, 12), s, '2026-12-10'), isTrue);
      expect(
          shouldNotify(
              DateTime(2026, 12, 10, 12), s.copyWith(notify: false), null),
          isFalse);
    });
  });

  group('widget', () {
    test('verdict, créneau et détails', () {
      final plan =
          advisor.plan(forecastFrom(openMeteoJson(start: day)), day, now: morning);
      final t = widgetTextsFor(plan, 0);
      expect(t.day, 'Aujourd’hui');
      expect(t.verdict, 'Vas-y.');
      expect(t.window, '9 h – 18 h');
      expect(t.detail, '16°, vent 8 km/h');
      expect(t.level, 'go');
    });

    test('invite à ouvrir l’app sans données', () {
      expect(widgetTextsFor(null, 0).window, contains('Ouvre l’app'));
    });
  });
}

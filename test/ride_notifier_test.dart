import 'package:ca_roule/logic/ride_advisor.dart';
import 'package:ca_roule/models/ride_settings.dart';
import 'package:ca_roule/notifications/ride_notifier.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final day = DateTime(2026, 12, 10);
  const advisor = RideAdvisor(RideSettings.defaults);

  group('rideNotificationFor', () {
    test('annonce le créneau quand ça roule', () {
      final plan = advisor.plan(forecastFrom(openMeteoJson(start: day)), day,
          now: DateTime(2026, 12, 10, 9));
      final message = rideNotificationFor(plan);
      expect(message, isNotNull);
      expect(message!.title, 'Vas-y, ça roule.');
      expect(message.body, contains('de 9 h à 18 h'));
    });

    test('se tait quand il pleut', () {
      final plan = advisor.plan(
          forecastFrom(openMeteoJson(start: day, rain: 2, rainChance: 90, code: 63)),
          day,
          now: DateTime(2026, 12, 10, 9));
      expect(rideNotificationFor(plan), isNull);
    });
  });

  group('shouldCheck', () {
    const settings = RideSettings.defaults;

    test('pas avant l’heure choisie', () {
      expect(shouldCheck(DateTime(2026, 12, 10, 7), settings, null), isFalse);
      expect(shouldCheck(DateTime(2026, 12, 10, 8), settings, null), isTrue);
    });

    test('une seule notification par jour', () {
      expect(
          shouldCheck(DateTime(2026, 12, 10, 12), settings, '2026-12-10'), isFalse);
      expect(
          shouldCheck(DateTime(2026, 12, 11, 12), settings, '2026-12-10'), isTrue);
    });

    test('rien si les notifications sont coupées', () {
      expect(
          shouldCheck(DateTime(2026, 12, 10, 12),
              settings.copyWith(notify: false), null),
          isFalse);
    });
  });
}

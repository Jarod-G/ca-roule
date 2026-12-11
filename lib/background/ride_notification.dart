import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../logic/ride_advisor.dart';
import '../models/ride_settings.dart';
import '../ui/french.dart';

const _channelId = 'ride_ok';

/// Texte de la notification, ou null s'il n'y a rien à annoncer.
({String title, String body})? rideNotificationFor(DayPlan plan) {
  if (plan.verdict != Verdict.go || plan.window == null) return null;
  final from = hourLabel(plan.windowStart!);
  final to = hourLabel(plan.windowEnd!);
  final c = plan.conditions;
  final details = c == null
      ? ''
      : ', ${c.tempMax.round()}°, vent ${c.windMax.round()} km/h';
  return (
    title: 'Go vélo : c’est le moment.',
    body: 'Meilleur créneau aujourd’hui : de $from à $to$details.',
  );
}

/// Faut-il notifier maintenant ? Une notification par jour au plus.
bool shouldNotify(DateTime now, RideSettings settings, String? lastNotified) {
  if (!settings.notify) return false;
  if (now.hour < settings.notifyFromHour) return false;
  return lastNotified != dayKey(now);
}

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

abstract final class RideNotification {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static Future<void> init() => _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_ride'),
        ),
      );

  static Future<void> askPermission() async {
    await init();
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  static Future<void> show(String title, String body) async {
    await init();
    await _plugin.show(
      id: 1,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Sorties possibles',
          channelDescription:
              'Prévient quand la météo du jour permet une sortie vélo.',
          importance: Importance.high,
          priority: Priority.high,
          color: Color(0xFFF6D31F),
        ),
      ),
    );
  }
}

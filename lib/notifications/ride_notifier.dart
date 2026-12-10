import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../home_controller.dart';
import '../logic/ride_advisor.dart';
import '../models/forecast.dart';
import '../models/ride_settings.dart';
import '../services/settings_store.dart';
import '../services/weather_service.dart';
import '../ui/french.dart';

const _taskName = 'ride-check';
const _lastNotifiedKey = 'last_ride_notification';
const _channelId = 'ride_ok';

/// Point d'entrée de la tâche de fond, appelé même quand l'app est fermée.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    DartPluginRegistrant.ensureInitialized();
    try {
      await RideNotifier.checkAndNotify(DateTime.now());
    } catch (_) {
      // Pas de réseau, API en panne : on réessaiera à la prochaine heure.
    }
    return true;
  });
}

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
    title: 'Vas-y, ça roule.',
    body: 'Meilleur moment aujourd’hui : de $from à $to$details.',
  );
}

/// Faut-il vérifier la météo maintenant ? Une notification par jour au plus.
bool shouldCheck(DateTime now, RideSettings settings, String? lastNotified) {
  if (!settings.notify) return false;
  if (now.hour < settings.notifyFromHour) return false;
  return lastNotified != _dayKey(now);
}

String _dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

abstract final class RideNotifier {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static Future<void> _init() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_ride'),
      ),
    );
  }

  /// À appeler au démarrage de l'app : programme ou annule la tâche de fond.
  static Future<void> sync(RideSettings settings, {bool askPermission = false}) async {
    await _init();
    if (!settings.notify) {
      await Workmanager().cancelByUniqueName(_taskName);
      return;
    }
    if (askPermission) {
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    }
    await Workmanager().registerPeriodicTask(
      _taskName,
      _taskName,
      frequency: const Duration(hours: 1),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  }

  static Future<void> initializeBackground() =>
      Workmanager().initialize(callbackDispatcher);

  static Future<void> checkAndNotify(DateTime now) async {
    const store = SettingsStore();
    final settings = await store.loadSettings();
    final prefs = await SharedPreferences.getInstance();
    if (!shouldCheck(now, settings, prefs.getString(_lastNotifiedKey))) return;

    // Dernière position connue de l'app : pas besoin de localisation en fond.
    final cached = await store.loadForecast();
    final place = cached?.place ?? HomeController.fallbackPlace;
    final data =
        await WeatherService().fetchRaw(place.latitude, place.longitude);
    final forecast = Forecast.fromOpenMeteo(data, fetchedAt: now);
    await store.saveForecast(data, place, now);

    final today = DateTime(now.year, now.month, now.day);
    final plan = RideAdvisor(settings).plan(forecast, today, now: now);
    final message = rideNotificationFor(plan);
    if (message == null) return;

    await _init();
    await _plugin.show(
      id: 1,
      title: message.title,
      body: message.body,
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
    await prefs.setString(_lastNotifiedKey, _dayKey(now));
  }
}

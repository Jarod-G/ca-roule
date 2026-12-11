import 'dart:ui';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../home_controller.dart';
import '../logic/ride_advisor.dart';
import '../services/forecast_repository.dart';
import '../services/settings_store.dart';
import 'home_widget_sync.dart';
import 'ride_notification.dart';

const _taskName = 'hourly-refresh';
const _lastNotifiedKey = 'last_ride_notification';

/// Point d'entrée de la tâche de fond, appelé même quand l'app est fermée.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    DartPluginRegistrant.ensureInitialized();
    try {
      await BackgroundRefresh.run(DateTime.now());
    } catch (_) {
      // Pas de réseau, API en panne : on réessaiera à la prochaine heure.
    }
    return true;
  });
}

/// Toutes les heures : météo à jour, widget à jour, notification si ça roule.
abstract final class BackgroundRefresh {
  static Future<void> initialize() =>
      Workmanager().initialize(callbackDispatcher);

  static Future<void> schedule() => Workmanager().registerPeriodicTask(
        _taskName,
        _taskName,
        frequency: const Duration(hours: 1),
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );

  static Future<void> run(DateTime now) async {
    const store = SettingsStore();
    final settings = await store.loadSettings();

    // Dernière position connue de l'app : pas de localisation en arrière-plan.
    final cached = await store.loadForecast();
    final place = cached?.place ?? HomeController.fallbackPlace;
    final forecast = await ForecastRepository(store: store).fetch(place, now);

    final advisor = RideAdvisor(settings);
    final today = DateTime(now.year, now.month, now.day);
    final todayPlan = advisor.plan(forecast, today, now: now);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final tomorrowPlan = forecast.hoursOf(tomorrow).isEmpty
        ? null
        : advisor.plan(forecast, tomorrow, now: now);

    final offset = HomeController.defaultOffset(todayPlan, tomorrowPlan);
    await pushToHomeWidget(offset == 0 ? todayPlan : tomorrowPlan, offset);

    final prefs = await SharedPreferences.getInstance();
    if (!shouldNotify(now, settings, prefs.getString(_lastNotifiedKey))) return;
    final message = rideNotificationFor(todayPlan);
    if (message == null) return;
    await RideNotification.show(message.title, message.body);
    await prefs.setString(_lastNotifiedKey, dayKey(now));
  }
}

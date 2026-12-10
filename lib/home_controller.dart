import 'package:flutter/foundation.dart';

import 'logic/ride_advisor.dart';
import 'models/forecast.dart';
import 'models/ride_settings.dart';
import 'services/location_service.dart';
import 'services/settings_store.dart';
import 'services/weather_service.dart';

class HomeController extends ChangeNotifier {
  HomeController({
    WeatherService? weather,
    LocationService location = const LocationService(),
    SettingsStore store = const SettingsStore(),
    DateTime Function()? clock,
  })  : _weather = weather ?? WeatherService(),
        _location = location,
        _store = store,
        _clock = clock ?? DateTime.now;

  final WeatherService _weather;
  final LocationService _location;
  final SettingsStore _store;
  final DateTime Function() _clock;

  /// Toulouse, si on n'a jamais eu de position.
  static const fallbackPlace =
      Place(43.6045, 1.4440, name: 'Toulouse', fromDevice: false);

  RideSettings settings = RideSettings.defaults;
  Forecast? forecast;
  Place? place;
  bool loading = false;

  /// Message à afficher quand la mise à jour a échoué.
  String? problem;

  /// 0 = aujourd'hui, 1 = demain.
  int dayOffset = 0;

  DateTime get now => _clock();

  DayPlan? planFor(int offset) {
    final f = forecast;
    if (f == null) return null;
    final today = DateTime(now.year, now.month, now.day);
    final day = today.add(Duration(days: offset));
    if (f.hoursOf(day).isEmpty) return null;
    return RideAdvisor(settings).plan(f, day, now: now);
  }

  DayPlan? get plan => planFor(dayOffset);

  Future<void> init() async {
    settings = await _store.loadSettings();
    final cached = await _store.loadForecast();
    if (cached != null) {
      forecast = cached.forecast;
      place = cached.place;
    }
    _pickDefaultDay();
    notifyListeners();
    await refresh();
  }

  Future<void> refresh() async {
    if (loading) return;
    loading = true;
    problem = null;
    notifyListeners();
    try {
      final located = await _location.locate();
      final target = located ??
          (place != null
              ? Place(place!.latitude, place!.longitude,
                  name: place!.name, fromDevice: false)
              : fallbackPlace);
      final data = await _weather.fetchRaw(target.latitude, target.longitude);
      final fetchedAt = now;
      forecast = Forecast.fromOpenMeteo(data, fetchedAt: fetchedAt);
      place = target;
      _pickDefaultDay();
      await _store.saveForecast(data, target, fetchedAt);
    } catch (_) {
      problem = forecast == null
          ? 'Impossible de récupérer la météo. Vérifie ta connexion, puis tire l’écran vers le bas.'
          : 'Pas de connexion : ce sont les dernières prévisions reçues.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void showDay(int offset) {
    dayOffset = offset;
    notifyListeners();
  }

  Future<void> updateSettings(RideSettings value) async {
    settings = value;
    notifyListeners();
    await _store.saveSettings(value);
  }

  /// Le soir, quand la journée est finie, on montre directement demain.
  void _pickDefaultDay() {
    final today = planFor(0);
    dayOffset = (today != null && !today.hasRideableHours && planFor(1) != null)
        ? 1
        : 0;
  }
}

import '../models/forecast.dart';
import 'location_service.dart';
import 'settings_store.dart';
import 'weather_service.dart';

/// Télécharge la météo d'un lieu et la garde en cache sur le téléphone.
/// Utilisé par l'app et par la tâche de fond.
class ForecastRepository {
  ForecastRepository({
    WeatherService? weather,
    this.store = const SettingsStore(),
  }) : _weather = weather ?? WeatherService();

  final WeatherService _weather;
  final SettingsStore store;

  Future<Forecast> fetch(Place place, DateTime now) async {
    final data = await _weather.fetchRaw(place.latitude, place.longitude);
    Map<String, dynamic>? air;
    try {
      air = await _weather.fetchAir(place.latitude, place.longitude);
    } catch (_) {
      // La qualité de l'air est un plus : la météo suffit pour le verdict.
    }
    await store.saveForecast(data, air, place, now);
    return Forecast.fromOpenMeteo(data, fetchedAt: now, airJson: air);
  }
}

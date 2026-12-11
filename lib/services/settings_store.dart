import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/forecast.dart';
import '../models/ride_settings.dart';
import 'location_service.dart';

class CachedForecast {
  const CachedForecast(this.forecast, this.place);
  final Forecast forecast;
  final Place place;
}

/// Réglages et dernière prévision, gardés uniquement sur le téléphone.
class SettingsStore {
  const SettingsStore();

  static const _settingsKey = 'ride_settings';
  static const _forecastKey = 'last_forecast';

  Future<RideSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null) return RideSettings.defaults;
    try {
      return RideSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return RideSettings.defaults;
    }
  }

  Future<void> saveSettings(RideSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  Future<CachedForecast?> loadForecast() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_forecastKey);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final forecast = Forecast.fromOpenMeteo(
        json['data'] as Map<String, dynamic>,
        fetchedAt: DateTime.parse(json['fetchedAt'] as String),
        airJson: json['air'] as Map<String, dynamic>?,
      );
      final place = Place(
        (json['lat'] as num).toDouble(),
        (json['lon'] as num).toDouble(),
        name: json['name'] as String?,
        fromDevice: json['fromDevice'] as bool? ?? true,
      );
      return CachedForecast(forecast, place);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveForecast(
    Map<String, dynamic> data,
    Map<String, dynamic>? air,
    Place place,
    DateTime fetchedAt,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _forecastKey,
      jsonEncode({
        'data': data,
        'air': air,
        'fetchedAt': fetchedAt.toIso8601String(),
        'lat': place.latitude,
        'lon': place.longitude,
        'name': place.name,
        'fromDevice': place.fromDevice,
      }),
    );
  }
}

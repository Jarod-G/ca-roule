import 'package:flutter/foundation.dart';

import 'logic/ride_advisor.dart';
import 'models/forecast.dart';
import 'models/ride_settings.dart';
import 'services/forecast_repository.dart';
import 'services/location_service.dart';
import 'services/settings_store.dart';

class HomeController extends ChangeNotifier {
  HomeController({
    ForecastRepository? repository,
    LocationService location = const LocationService(),
    SettingsStore store = const SettingsStore(),
    DateTime Function()? clock,
    this.onPlansChanged,
  })  : _repository = repository ?? ForecastRepository(store: store),
        _location = location,
        _store = store,
        _clock = clock ?? DateTime.now;

  final ForecastRepository _repository;
  final LocationService _location;
  final SettingsStore _store;
  final DateTime Function() _clock;

  /// Appelé quand le verdict peut avoir changé (pour le widget).
  final void Function(HomeController)? onPlansChanged;

  /// Nombre de jours affichés dans l'aperçu de la semaine.
  static const days = 7;

  /// Toulouse, si on n'a jamais eu de position.
  static const fallbackPlace =
      Place(43.6045, 1.4440, name: 'Toulouse', fromDevice: false);

  RideSettings _settings = RideSettings.defaults;
  RideSettings get settings => _settings;

  Forecast? _forecast;
  Forecast? get forecast => _forecast;
  set forecast(Forecast? value) {
    _forecast = value;
    _plans = null;
  }

  Place? place;
  bool loading = false;

  /// Message à afficher quand la mise à jour a échoué.
  String? problem;

  /// 0 = aujourd'hui, 1 = demain…
  int dayOffset = 0;

  DateTime get now => _clock();

  List<DayPlan?>? _plans;

  /// Le verdict de chaque jour, de aujourd'hui à J+6 (null si pas de données).
  List<DayPlan?> get plans => _plans ??= _computePlans();

  List<DayPlan?> _computePlans() {
    final f = _forecast;
    if (f == null) return List.filled(days, null);
    final t = now;
    final today = DateTime(t.year, t.month, t.day);
    final advisor = RideAdvisor(_settings);
    return [
      for (var i = 0; i < days; i++)
        () {
          final day = DateTime(today.year, today.month, today.day + i);
          return f.hoursOf(day).isEmpty ? null : advisor.plan(f, day, now: t);
        }(),
    ];
  }

  DayPlan? planFor(int offset) =>
      offset >= 0 && offset < days ? plans[offset] : null;

  DayPlan? get plan => planFor(dayOffset);

  /// Le soir, quand la journée est finie, on regarde directement demain.
  static int defaultOffset(DayPlan? today, DayPlan? tomorrow) =>
      (today != null && !today.hasRideableHours && tomorrow != null) ? 1 : 0;

  Future<void> init() async {
    _settings = await _store.loadSettings();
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
    _plans = null; // l'heure a pu avancer
    notifyListeners();
    try {
      final located = await _location.locate();
      final target = located ??
          (place != null
              ? Place(place!.latitude, place!.longitude,
                  name: place!.name, fromDevice: false)
              : fallbackPlace);
      forecast = await _repository.fetch(target, now);
      place = target;
      _pickDefaultDay();
    } catch (_) {
      problem = _forecast == null
          ? 'Impossible de récupérer la météo. Vérifie ta connexion, puis tire l’écran vers le bas.'
          : 'Pas de connexion : ce sont les dernières prévisions reçues.';
    } finally {
      loading = false;
      notifyListeners();
      onPlansChanged?.call(this);
    }
  }

  void showDay(int offset) {
    dayOffset = offset;
    notifyListeners();
  }

  Future<void> updateSettings(RideSettings value) async {
    _settings = value;
    _plans = null;
    notifyListeners();
    await _store.saveSettings(value);
    onPlansChanged?.call(this);
  }

  void _pickDefaultDay() {
    dayOffset = defaultOffset(planFor(0), planFor(1));
  }
}

import 'package:material_ui/material_ui.dart';

/// Codes météo WMO utilisés par Open-Meteo.
abstract final class WeatherCodes {
  static bool isThunder(int c) => c >= 95;
  static bool isSnow(int c) => (c >= 71 && c <= 77) || c == 85 || c == 86;
  static bool isFreezing(int c) => c == 56 || c == 57 || c == 66 || c == 67;
  static bool isFog(int c) => c == 45 || c == 48;

  static String label(int c) {
    if (c == 0) return 'Grand soleil';
    if (c == 1) return 'Plutôt dégagé';
    if (c == 2) return 'Quelques nuages';
    if (c == 3) return 'Couvert';
    if (isFog(c)) return 'Brouillard';
    if (c >= 51 && c <= 55) return 'Bruine';
    if (isFreezing(c)) return 'Pluie verglaçante';
    if (c >= 61 && c <= 65) return 'Pluie';
    if (isSnow(c)) return 'Neige';
    if (c >= 80 && c <= 82) return 'Averses';
    if (isThunder(c)) return 'Orages';
    return 'Ciel variable';
  }

  static IconData icon(int c) {
    if (c <= 1) return Icons.wb_sunny_outlined;
    if (c == 2) return Icons.wb_cloudy_outlined;
    if (c == 3) return Icons.cloud_outlined;
    if (isFog(c)) return Icons.foggy;
    if (isSnow(c)) return Icons.ac_unit;
    if (isThunder(c)) return Icons.thunderstorm_outlined;
    return Icons.water_drop_outlined;
  }

  /// Gravité, pour retenir le temps le plus marquant d'un créneau.
  static int severity(int c) {
    if (isThunder(c)) return 9;
    if (isFreezing(c)) return 8;
    if (isSnow(c)) return 7;
    if (c >= 61) return 6;
    if (c >= 51) return 5;
    if (isFog(c)) return 4;
    return c; // 0..3
  }
}

/// « nord », « sud-ouest »… d'où vient le vent.
String windFrom(int degrees) {
  const names = [
    'nord',
    'nord-est',
    'est',
    'sud-est',
    'sud',
    'sud-ouest',
    'ouest',
    'nord-ouest',
  ];
  final i = (((degrees % 360) + 22.5) ~/ 45) % 8;
  final name = names[i];
  final elided = name.startsWith('e') || name.startsWith('o');
  return elided ? "vent d'$name" : 'vent du $name';
}

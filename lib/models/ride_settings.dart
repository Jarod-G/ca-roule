/// Ce que tu tolères pour sortir le vélo.
class RideSettings {
  const RideSettings({
    required this.minTemp,
    required this.maxWind,
    required this.minHours,
    required this.drizzleOk,
  });

  static const defaults =
      RideSettings(minTemp: 5, maxWind: 25, minHours: 2, drizzleOk: false);

  /// Ressenti minimum acceptable, en °C.
  final double minTemp;

  /// Vent moyen maximum acceptable, en km/h.
  final double maxWind;

  /// Durée minimale d'une sortie, en heures.
  final int minHours;

  /// Une petite bruine ne te fait pas peur.
  final bool drizzleOk;

  RideSettings copyWith({
    double? minTemp,
    double? maxWind,
    int? minHours,
    bool? drizzleOk,
  }) =>
      RideSettings(
        minTemp: minTemp ?? this.minTemp,
        maxWind: maxWind ?? this.maxWind,
        minHours: minHours ?? this.minHours,
        drizzleOk: drizzleOk ?? this.drizzleOk,
      );

  Map<String, dynamic> toJson() => {
        'minTemp': minTemp,
        'maxWind': maxWind,
        'minHours': minHours,
        'drizzleOk': drizzleOk,
      };

  factory RideSettings.fromJson(Map<String, dynamic> json) => RideSettings(
        minTemp: (json['minTemp'] as num?)?.toDouble() ?? defaults.minTemp,
        maxWind: (json['maxWind'] as num?)?.toDouble() ?? defaults.maxWind,
        minHours: (json['minHours'] as num?)?.toInt() ?? defaults.minHours,
        drizzleOk: json['drizzleOk'] as bool? ?? defaults.drizzleOk,
      );
}

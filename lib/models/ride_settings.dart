/// Ce que tu tolères pour sortir le vélo.
class RideSettings {
  const RideSettings({
    required this.minTemp,
    required this.maxWind,
    required this.minHours,
    required this.drizzleOk,
    this.notify = true,
    this.notifyFromHour = 8,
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

  /// Notification quand le verdict du jour est « Vas-y. ».
  final bool notify;

  /// Pas de notification avant cette heure.
  final int notifyFromHour;

  RideSettings copyWith({
    double? minTemp,
    double? maxWind,
    int? minHours,
    bool? drizzleOk,
    bool? notify,
    int? notifyFromHour,
  }) =>
      RideSettings(
        minTemp: minTemp ?? this.minTemp,
        maxWind: maxWind ?? this.maxWind,
        minHours: minHours ?? this.minHours,
        drizzleOk: drizzleOk ?? this.drizzleOk,
        notify: notify ?? this.notify,
        notifyFromHour: notifyFromHour ?? this.notifyFromHour,
      );

  Map<String, dynamic> toJson() => {
        'minTemp': minTemp,
        'maxWind': maxWind,
        'minHours': minHours,
        'drizzleOk': drizzleOk,
        'notify': notify,
        'notifyFromHour': notifyFromHour,
      };

  factory RideSettings.fromJson(Map<String, dynamic> json) => RideSettings(
        minTemp: (json['minTemp'] as num?)?.toDouble() ?? defaults.minTemp,
        maxWind: (json['maxWind'] as num?)?.toDouble() ?? defaults.maxWind,
        minHours: (json['minHours'] as num?)?.toInt() ?? defaults.minHours,
        drizzleOk: json['drizzleOk'] as bool? ?? defaults.drizzleOk,
        notify: json['notify'] as bool? ?? defaults.notify,
        notifyFromHour:
            (json['notifyFromHour'] as num?)?.toInt() ?? defaults.notifyFromHour,
      );
}

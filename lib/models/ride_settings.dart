/// Le vélo que tu sors : il change ce qui compte dans le verdict.
enum Bike {
  /// Chemins : la boue après la pluie pèse lourd.
  gravel('Gravel'),

  /// Route : le vent et la chaussée mouillée comptent plus.
  road('Route'),

  /// Ville ou VTC : on tolère un peu plus de vent, la boue ne compte pas.
  city('Ville');

  const Bike(this.label);
  final String label;
}

/// Ce que tu tolères pour sortir le vélo.
class RideSettings {
  const RideSettings({
    required this.minTemp,
    required this.maxWind,
    required this.minHours,
    required this.drizzleOk,
    this.bike = Bike.gravel,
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

  final Bike bike;

  /// Notification quand le verdict du jour est « Vas-y. ».
  final bool notify;

  /// Pas de notification avant cette heure.
  final int notifyFromHour;

  RideSettings copyWith({
    double? minTemp,
    double? maxWind,
    int? minHours,
    bool? drizzleOk,
    Bike? bike,
    bool? notify,
    int? notifyFromHour,
  }) =>
      RideSettings(
        minTemp: minTemp ?? this.minTemp,
        maxWind: maxWind ?? this.maxWind,
        minHours: minHours ?? this.minHours,
        drizzleOk: drizzleOk ?? this.drizzleOk,
        bike: bike ?? this.bike,
        notify: notify ?? this.notify,
        notifyFromHour: notifyFromHour ?? this.notifyFromHour,
      );

  Map<String, dynamic> toJson() => {
        'minTemp': minTemp,
        'maxWind': maxWind,
        'minHours': minHours,
        'drizzleOk': drizzleOk,
        'bike': bike.name,
        'notify': notify,
        'notifyFromHour': notifyFromHour,
      };

  factory RideSettings.fromJson(Map<String, dynamic> json) => RideSettings(
        minTemp: (json['minTemp'] as num?)?.toDouble() ?? defaults.minTemp,
        maxWind: (json['maxWind'] as num?)?.toDouble() ?? defaults.maxWind,
        minHours: (json['minHours'] as num?)?.toInt() ?? defaults.minHours,
        drizzleOk: json['drizzleOk'] as bool? ?? defaults.drizzleOk,
        bike: Bike.values.firstWhere(
          (b) => b.name == json['bike'],
          orElse: () => defaults.bike,
        ),
        notify: json['notify'] as bool? ?? defaults.notify,
        notifyFromHour:
            (json['notifyFromHour'] as num?)?.toInt() ?? defaults.notifyFromHour,
      );
}

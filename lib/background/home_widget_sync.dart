import 'package:home_widget/home_widget.dart';

import '../logic/ride_advisor.dart';
import '../ui/french.dart';

/// Nom complet de la classe Kotlin du widget.
const _widgetClass = 'fr.jarodg.go_velo.GoVeloWidget';

/// Textes affichés par le widget pour un jour donné.
typedef WidgetTexts = ({
  String day,
  String verdict,
  String window,
  String detail,
  String level,
});

WidgetTexts widgetTextsFor(DayPlan? plan, int offset) {
  if (plan == null) {
    return (
      day: 'Go Vélo',
      verdict: '…',
      window: 'Ouvre l’app pour charger la météo',
      detail: '',
      level: 'maybe',
    );
  }
  final c = plan.conditions;
  return (
    day: offset == 0 ? 'Aujourd’hui' : 'Demain',
    verdict: switch (plan.verdict) {
      Verdict.go => 'Vas-y.',
      Verdict.maybe => 'Jouable.',
      Verdict.no => 'Non.',
    },
    window: plan.window == null
        ? 'Pas de bon créneau'
        : '${hourLabel(plan.windowStart!)} – ${hourLabel(plan.windowEnd!)}',
    detail: c == null
        ? ''
        : '${c.tempMax.round()}°, vent ${c.windMax.round()} km/h',
    level: plan.verdict.name,
  );
}

/// Envoie le verdict au widget de l'écran d'accueil.
Future<void> pushToHomeWidget(DayPlan? plan, int offset) async {
  final t = widgetTextsFor(plan, offset);
  await Future.wait([
    HomeWidget.saveWidgetData<String>('day', t.day),
    HomeWidget.saveWidgetData<String>('verdict', t.verdict),
    HomeWidget.saveWidgetData<String>('window', t.window),
    HomeWidget.saveWidgetData<String>('detail', t.detail),
    HomeWidget.saveWidgetData<String>('level', t.level),
  ]);
  await HomeWidget.updateWidget(qualifiedAndroidName: _widgetClass);
}

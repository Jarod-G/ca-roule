import 'package:go_velo/home_controller.dart';
import 'package:go_velo/services/location_service.dart';
import 'package:go_velo/theme.dart';
import 'package:go_velo/ui/home_screen.dart';
import 'package:go_velo/ui/week_strip.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  testWidgets('affiche le verdict, le créneau et les conseils', (tester) async {
    // Écran de téléphone assez haut pour que toute la liste soit construite.
    tester.view.physicalSize = const Size(412, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final controller =
        HomeController(clock: () => DateTime(2026, 12, 10, 7, 45))
          ..forecast = forecastFrom(openMeteoJson(start: DateTime(2026, 12, 10)))
          ..place = const Place(43.6, 1.44, name: 'Toulouse');

    final plan = controller.plan!;
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: Scaffold(
        body: DayView(
          controller: controller,
          plan: plan,
          style: VerdictStyle.of(plan.verdict),
          onOpenSettings: () {},
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Vas-y.'), findsOneWidget);
    expect(find.text('Le meilleur moment : de 8 h à 18 h.'), findsOneWidget);
    expect(find.text('Toulouse'), findsOneWidget);
    expect(find.text('Avant de partir'), findsOneWidget);
  });

  testWidgets('la barre de la semaine change de jour au toucher', (tester) async {
    final controller =
        HomeController(clock: () => DateTime(2026, 12, 10, 7, 45))
          ..forecast = forecastFrom(openMeteoJson(start: DateTime(2026, 12, 10)));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => WeekStrip(
            plans: controller.plans,
            selected: controller.dayOffset,
            style: VerdictStyle.of(controller.plan!.verdict),
            onSelect: controller.showDay,
          ),
        ),
      ),
    ));
    expect(find.text('auj.'), findsOneWidget);
    await tester.tap(find.text('ven.'));
    await tester.pump();
    expect(controller.dayOffset, 1);
  });
}

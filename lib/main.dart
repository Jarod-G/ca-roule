import 'package:material_ui/material_ui.dart';

import 'background/background_refresh.dart';
import 'background/home_widget_sync.dart';
import 'home_controller.dart';
import 'theme.dart';
import 'ui/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await BackgroundRefresh.initialize();
  } catch (_) {
    // Widget et notifications sont un bonus : l'app doit s'ouvrir quoi qu'il arrive.
  }
  runApp(GoVeloApp(controller: HomeController(onPlansChanged: _syncWidget)));
}

/// Le widget montre aujourd'hui, ou demain une fois la journée finie.
void _syncWidget(HomeController c) {
  final offset = HomeController.defaultOffset(c.planFor(0), c.planFor(1));
  pushToHomeWidget(c.planFor(offset), offset).catchError((_) {});
}

class GoVeloApp extends StatelessWidget {
  const GoVeloApp({super.key, required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Go Vélo',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: HomeScreen(controller: controller),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import 'home_controller.dart';
import 'notifications/ride_notifier.dart';
import 'theme.dart';
import 'ui/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await RideNotifier.initializeBackground();
  } catch (_) {
    // Les notifications sont un bonus : l'app doit s'ouvrir quoi qu'il arrive.
  }
  runApp(CaRouleApp(controller: HomeController()));
}

class CaRouleApp extends StatelessWidget {
  const CaRouleApp({super.key, required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ça roule ?',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: HomeScreen(controller: controller),
    );
  }
}

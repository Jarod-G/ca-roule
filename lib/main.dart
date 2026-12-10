import 'package:material_ui/material_ui.dart';

import 'home_controller.dart';
import 'theme.dart';
import 'ui/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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

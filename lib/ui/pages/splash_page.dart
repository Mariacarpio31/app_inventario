import 'package:material_ui/material_ui.dart';

/// Se ve mientras se comprueba si hay una sesión guardada.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

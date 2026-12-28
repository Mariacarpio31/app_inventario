import 'package:flutter_test/flutter_test.dart';
import 'package:inventarios_app/app.dart';
import 'package:inventarios_app/data/storage/token_storage.dart';
import 'package:material_ui/material_ui.dart';

/// Pasa el tiempo suficiente para que el repositorio falso responda.
Future<void> esperar(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

/// Abre la app con el token en memoria (en las pruebas no hay almacén seguro).
Future<void> abrirApp(
  WidgetTester tester, [
  MemoriaTokenStorage? storage,
]) async {
  await tester.pumpWidget(App(tokenStorage: storage ?? MemoriaTokenStorage()));
  await esperar(tester);
}

/// Escribe las credenciales de demostración y toca «Iniciar sesión».
Future<void> entrar(
  WidgetTester tester, {
  String email = 'admin@inventarios.com',
  String clave = 'Admin1234',
}) async {
  await tester.enterText(find.byType(TextFormField).at(0), email);
  await tester.enterText(find.byType(TextFormField).at(1), clave);
  await tester.tap(find.text('Iniciar sesión'));
  await esperar(tester); // login y perfil
  await esperar(tester); // la primera página de productos
}

Future<void> irA(WidgetTester tester, String pestana) async {
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(pestana),
    ),
  );
  await esperar(tester);
}

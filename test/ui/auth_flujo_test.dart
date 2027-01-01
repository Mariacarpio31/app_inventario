import 'package:flutter_test/flutter_test.dart';
import 'package:inventarios_app/data/storage/token_storage.dart';
import 'package:inventarios_app/state/auth_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../helpers/app_de_prueba.dart';

void main() {
  testWidgets('el bodeguero no ve crear, editar ni eliminar', (tester) async {
    await abrirApp(tester);
    await entrar(tester, email: 'bodega@inventarios.com', clave: 'Bodega123');
    expect(find.text('Taladro percutor 650W'), findsOneWidget);
    expect(find.text('Agregar'), findsNothing);

    await tester.tap(find.text('Taladro percutor 650W'));
    await esperar(tester);
    expect(find.byTooltip('Editar'), findsNothing);
    expect(find.byTooltip('Eliminar'), findsNothing);
    await tester.pageBack();
    await esperar(tester);

    await irA(tester, 'Categorías');
    expect(find.text('Herramientas'), findsOneWidget);
    expect(find.text('Agregar'), findsNothing);
    expect(find.byTooltip('Eliminar'), findsNothing);
  });

  testWidgets('cerrar sesión borra el token; la siguiente sesión es nueva', (
    tester,
  ) async {
    final storage = MemoriaTokenStorage();
    await abrirApp(tester, storage);
    await entrar(tester);
    expect(find.text('Agregar'), findsOneWidget);

    await irA(tester, 'Perfil');
    expect(find.text('admin@inventarios.com'), findsOneWidget);
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cerrar sesión').last); // confirmar
    await esperar(tester);

    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(await storage.leer(), isNull);

    // Entra otra persona: ve lo de su rol, no lo que dejó la anterior.
    await entrar(tester, email: 'bodega@inventarios.com', clave: 'Bodega123');
    expect(find.text('Taladro percutor 650W'), findsOneWidget);
    expect(find.text('Agregar'), findsNothing);
  });

  testWidgets('con la sesión guardada se entra directo', (tester) async {
    await abrirApp(tester, MemoriaTokenStorage('demo:admin@inventarios.com'));
    expect(find.text('Taladro percutor 650W'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsNothing);
  });

  testWidgets('si la sesión vence se vuelve al login y luego se carga bien', (
    tester,
  ) async {
    await abrirApp(tester);
    await entrar(tester);
    await irA(tester, 'Categorías');

    final contexto = tester.element(find.text('Herramientas'));
    await contexto.read<AuthProvider>().sesionVencida();
    await esperar(tester);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.textContaining('Tu sesión venció'), findsOneWidget);

    // Se cierra el snackbar antes de volver a tocar el formulario.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await entrar(tester);
    await irA(tester, 'Categorías');
    expect(find.text('Herramientas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('registro: valida como la API y entra como bodeguero', (
    tester,
  ) async {
    await abrirApp(tester);
    await tester.tap(find.text('Crear cuenta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Ana');
    await tester.enterText(find.byType(TextFormField).at(1), 'ana@nuevo.com');
    await tester.enterText(find.byType(TextFormField).at(2), '123');
    await tester.tap(find.text('Registrarme'));
    await tester.pumpAndSettle();
    expect(find.text('Mínimo 8 caracteres'), findsWidgets);

    await tester.enterText(find.byType(TextFormField).at(2), '12345678');
    await tester.tap(find.text('Registrarme'));
    await esperar(tester);
    await esperar(tester);
    await esperar(tester);
    expect(find.text('Taladro percutor 650W'), findsOneWidget);
    expect(find.text('Agregar'), findsNothing);
  });
}

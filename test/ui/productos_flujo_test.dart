import 'package:flutter_test/flutter_test.dart';
import 'package:inventarios_app/app.dart';
import 'package:material_ui/material_ui.dart';

/// Sin API_BASE_URL la app usa el repositorio falso, que se porta como la API:
/// filtra, pagina y responde 404 y 409. Cada petición tarda 600 ms.
void main() {
  Future<void> esperar(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  }

  Future<void> iniciarSesion(WidgetTester tester) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'admin@inventarios.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Admin1234');
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    await esperar(tester); // la primera página de productos
  }

  testWidgets('Productos: scroll infinito, búsqueda con espera y filtros', (
    tester,
  ) async {
    await iniciarSesion(tester);
    expect(find.text('Taladro percutor 650W'), findsOneWidget);
    expect(find.text('Toma eléctrica doble'), findsNothing); // 12.º: página 2

    // --- Scroll infinito: al llegar al final se pide la página 2 ---
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await esperar(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(find.text('Toma eléctrica doble'), findsOneWidget);

    // --- Búsqueda: espera a que se deje de escribir (400 ms) y consulta ---
    await tester.enterText(find.byType(TextField).first, 'guantes');
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Guantes de nitrilo (caja)'), findsNothing);
    await esperar(tester);
    expect(find.text('Guantes de nitrilo (caja)'), findsOneWidget);
    expect(find.text('Taladro percutor 650W'), findsNothing);

    // --- Filtro por estado de stock (se aplica sobre lo cargado) ---
    await tester.enterText(find.byType(TextField).first, '');
    await esperar(tester);
    await tester.tap(find.widgetWithText(FilterChip, 'Stock bajo'));
    await tester.pumpAndSettle();
    expect(find.text('Cable eléctrico 12 AWG (rollo)'), findsOneWidget);
    expect(find.text('Taladro percutor 650W'), findsNothing);
  });

  testWidgets(
    'Productos: crear (con un 409 por código repetido) y eliminar (409)',
    (tester) async {
      await iniciarSesion(tester);

      // --- Crear con un código que ya existe: la API responde 409 ---
      await tester.tap(find.text('Agregar'));
      await tester.pumpAndSettle();
      await esperar(tester); // las categorías del desplegable
      await tester.enterText(find.byType(TextFormField).at(0), 'HER-0012');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Producto nuevo',
      );
      await tester.enterText(find.byType(TextFormField).at(3), '15.50');
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Herramientas').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await esperar(tester);
      expect(
        find.text('Ya existe un registro con ese valor único'),
        findsOneWidget,
      );
      expect(
        find.text('Nuevo producto'),
        findsOneWidget,
      ); // sigue en el formulario

      // --- Con un código nuevo se guarda y se vuelve a la lista ---
      await tester.pump(
        const Duration(seconds: 5),
      ); // se cierra el snackbar del 409
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'HER-0099');
      await tester.ensureVisible(find.text('Guardar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await esperar(tester);
      expect(find.text('Producto guardado'), findsOneWidget);
      expect(find.text('Nuevo producto'), findsNothing);

      // --- Eliminar un producto que tiene movimientos: 409 ---
      await tester.tap(find.text('Taladro percutor 650W'));
      await tester.pumpAndSettle();
      await esperar(tester); // el detalle se pide por id
      await tester.tap(find.byTooltip('Eliminar'));
      await tester.pumpAndSettle();
      expect(find.text('¿Eliminar producto?'), findsOneWidget);
      await tester.tap(find.text('Eliminar'));
      await esperar(tester);
      expect(find.textContaining('Operación no permitida'), findsOneWidget);
      expect(find.text('Detalle'), findsOneWidget); // no se borró
    },
  );
}

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventarios_app/core/errors/app_exception.dart';
import 'package:inventarios_app/core/network/api_client.dart';
import 'package:inventarios_app/data/repositories/productos_repository.dart';

import '../helpers/api_falsa.dart';

/// La API devuelve `precio` como texto (Decimal de Prisma) y `categoria`
/// embebida con `{ id, nombre }`.
Map<String, dynamic> _productoJson(int id) => {
  'id': id,
  'codigo': 'HER-00${id.toString().padLeft(2, '0')}',
  'nombre': 'Producto $id',
  'descripcion': null,
  'precio': '48.90',
  'stock': 10,
  'stockMinimo': 5,
  'categoriaId': 1,
  'categoria': {'id': 1, 'nombre': 'Herramientas'},
};

void main() {
  late ApiFalsa api;
  late ApiProductosRepository repo;

  setUp(() async {
    api = ApiFalsa();
    await api.iniciar();
    repo = ApiProductosRepository(
      crearDio(baseUrl: api.url, leerToken: () async => 't'),
    );
  });
  tearDown(() => api.cerrar());

  test('listar manda la página y los filtros, y lee { data, meta }', () async {
    api.responder = (r, _) => json(r, 200, {
      'data': [_productoJson(1), _productoJson(2)],
      'meta': {'total': 12, 'page': 2, 'limit': 5, 'totalPages': 3},
    });

    final pagina = await repo.listar(
      page: 2,
      limit: 5,
      search: '  her ',
      categoriaId: 3,
    );

    final p = api.recibidas.single;
    expect(p.ruta, '/productos');
    expect(p.consulta, {
      'page': '2',
      'limit': '5',
      'search': 'her',
      'categoriaId': '3',
    });
    expect(pagina.items.map((e) => e.nombre), ['Producto 1', 'Producto 2']);
    expect(pagina.items.first.precio, 48.90); // texto → double
    expect(pagina.items.first.categoria.nombre, 'Herramientas');
    expect(pagina.total, 12);
    expect(pagina.hayMas, isTrue); // página 2 de 3
  });

  test('sin filtros no se mandan search ni categoriaId', () async {
    api.responder = (r, _) => json(r, 200, {
      'data': <Object>[],
      'meta': {'total': 0, 'page': 1, 'limit': 10, 'totalPages': 0},
    });

    final pagina = await repo.listar(search: '   ');

    expect(api.recibidas.single.consulta, {'page': '1', 'limit': '10'});
    expect(pagina.hayMas, isFalse);
  });

  test('obtener un producto que no existe da un AppException 404', () async {
    api.responder = (r, _) => json(r, 404, {
      'statusCode': 404,
      'message': 'El producto 99 no existe',
    });

    await expectLater(
      repo.obtener(99),
      throwsA(
        isA<AppException>()
            .having((e) => e.statusCode, 'código', 404)
            .having((e) => e.message, 'mensaje', 'El producto 99 no existe'),
      ),
    );
  });

  test('crear envía el cuerpo SIN stock ni campos vacíos', () async {
    api.responder = (r, _) => json(r, 201, _productoJson(7));

    await repo.crear(
      codigo: ' HER-0007 ',
      nombre: 'Producto 7',
      descripcion: '  ',
      precio: 48.9,
      categoriaId: 1,
    );

    final p = api.recibidas.single;
    expect(p.metodo, 'POST');
    expect(jsonDecode(p.cuerpo), {
      'codigo': 'HER-0007',
      'nombre': 'Producto 7',
      'precio': 48.9,
      'categoriaId': 1,
    });
  });

  test('un código repetido llega como 409 con el mensaje de la API', () async {
    api.responder = (r, _) => json(r, 409, {
      'statusCode': 409,
      'message': 'Ya existe un registro con ese valor único',
    });

    await expectLater(
      repo.crear(
        codigo: 'HER-0001',
        nombre: 'Repetido',
        precio: 10,
        categoriaId: 1,
      ),
      throwsA(
        isA<AppException>()
            .having((e) => e.statusCode, 'código', 409)
            .having((e) => e.message, 'mensaje', contains('valor único')),
      ),
    );
  });

  test('actualizar usa PATCH y eliminar con movimientos da 409', () async {
    api.responder = (r, _) => json(r, 200, _productoJson(7));
    await repo.actualizar(
      7,
      codigo: 'HER-0007',
      nombre: 'Nuevo',
      precio: 12.5,
      categoriaId: 1,
    );
    expect(api.recibidas.single.metodo, 'PATCH');
    expect(api.recibidas.single.ruta, '/productos/7');
    expect(
      jsonDecode(api.recibidas.single.cuerpo).containsKey('stock'),
      isFalse,
    );

    api.responder = (r, _) => json(r, 409, {
      'statusCode': 409,
      'message': 'Operación no permitida: hay registros relacionados',
    });
    await expectLater(
      repo.eliminar(7),
      throwsA(isA<AppException>().having((e) => e.statusCode, 'código', 409)),
    );
    expect(api.recibidas.last.metodo, 'DELETE');
  });
}

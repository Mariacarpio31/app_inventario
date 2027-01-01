import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventarios_app/core/errors/app_exception.dart';
import 'package:inventarios_app/data/models/categoria.dart';
import 'package:inventarios_app/data/models/enums.dart';
import 'package:inventarios_app/data/models/pagina.dart';
import 'package:inventarios_app/data/models/producto.dart';
import 'package:inventarios_app/data/repositories/productos_repository.dart';
import 'package:inventarios_app/state/carga_notifier.dart';
import 'package:inventarios_app/state/productos_provider.dart';

const _categoria = Categoria(id: 1, nombre: 'Herramientas');

/// Los productos pares están agotados y los impares, disponibles.
Producto _producto(int n) => Producto(
  id: n,
  codigo: 'HER-${n.toString().padLeft(4, '0')}',
  nombre: 'Producto $n',
  stock: n.isEven ? 0 : 20,
  stockMinimo: 5,
  precio: 10,
  categoria: _categoria,
);

/// Repositorio falso en memoria que filtra y pagina como la API.
class _RepoFalso implements ProductosRepository {
  _RepoFalso(int cantidad)
    : datos = [for (var i = 1; i <= cantidad; i++) _producto(i)];

  final List<Producto> datos;
  final llamadas = <({int page, String? search, int? categoriaId})>[];
  AppException? fallo;

  /// Con `retener`, cada listado espera a que la prueba lo libere: así se
  /// controla en qué orden "llegan" las respuestas.
  bool retener = false;
  final pendientes = <Completer<void>>[];

  @override
  Future<Pagina<Producto>> listar({
    int page = 1,
    int limit = 10,
    String? search,
    int? categoriaId,
  }) async {
    llamadas.add((page: page, search: search, categoriaId: categoriaId));
    if (retener) {
      final espera = Completer<void>();
      pendientes.add(espera);
      await espera.future;
    }
    if (fallo != null) throw fallo!;
    final q = (search ?? '').toLowerCase();
    final coinciden = datos
        .where(
          (p) =>
              (categoriaId == null || p.categoria.id == categoriaId) &&
              (q.isEmpty ||
                  p.nombre.toLowerCase().contains(q) ||
                  p.codigo.toLowerCase().contains(q)),
        )
        .toList();
    return Pagina(
      items: coinciden.skip((page - 1) * limit).take(limit).toList(),
      total: coinciden.length,
      pagina: page,
      limite: limit,
      totalPaginas: (coinciden.length / limit).ceil(),
    );
  }

  @override
  Future<Producto> obtener(int id) async {
    if (fallo != null) throw fallo!;
    return datos.firstWhere(
      (p) => p.id == id,
      orElse: () =>
          throw AppException('El producto $id no existe', statusCode: 404),
    );
  }

  @override
  Future<Producto> crear({
    required String codigo,
    required String nombre,
    String? descripcion,
    required double precio,
    int? stockMinimo,
    required int categoriaId,
  }) async {
    if (fallo != null) throw fallo!;
    final p = Producto(
      id: datos.length + 1,
      codigo: codigo,
      nombre: nombre,
      descripcion: descripcion,
      precio: precio,
      stock: 0,
      stockMinimo: stockMinimo ?? 0,
      categoria: _categoria,
    );
    datos.add(p);
    return p;
  }

  @override
  Future<Producto> actualizar(
    int id, {
    required String codigo,
    required String nombre,
    String? descripcion,
    required double precio,
    int? stockMinimo,
    required int categoriaId,
  }) => crear(
    codigo: codigo,
    nombre: nombre,
    descripcion: descripcion,
    precio: precio,
    stockMinimo: stockMinimo,
    categoriaId: categoriaId,
  );

  @override
  Future<void> eliminar(int id) async {
    if (fallo != null) throw fallo!;
    datos.removeWhere((p) => p.id == id);
  }
}

/// Deja correr los futuros que ya están listos.
Future<void> _soltar() => Future<void>.delayed(Duration.zero);

void main() {
  late _RepoFalso repo;
  late ProductosProvider provider;

  setUp(() {
    repo = _RepoFalso(25);
    provider = ProductosProvider(
      repo,
      limite: 10,
      espera: const Duration(milliseconds: 50),
    );
  });
  tearDown(() => provider.dispose());

  test('la primera página llega con el total y avisa que hay más', () async {
    final estados = <EstadoCarga>[];
    provider.addListener(() => estados.add(provider.estadoCarga));

    await provider.cargar();

    expect(estados, [EstadoCarga.cargando, EstadoCarga.datos]);
    expect(provider.items, hasLength(10));
    expect(provider.total, 25);
    expect(provider.hayMas, isTrue);
  });

  test('cargarMas agrega las páginas siguientes hasta el final', () async {
    await provider.cargar();
    await provider.cargarMas();
    await provider.cargarMas();

    expect(provider.items, hasLength(25));
    expect(provider.hayMas, isFalse);

    await provider.cargarMas(); // ya no hay más: no consulta
    expect(repo.llamadas.map((l) => l.page), [1, 2, 3]);
  });

  test('buscar espera a que se deje de escribir: una sola consulta', () async {
    provider.buscar('producto 1');
    provider.buscar('producto 12');
    expect(repo.llamadas, isEmpty); // todavía no consultó

    await Future<void>.delayed(const Duration(milliseconds: 150));

    expect(repo.llamadas, hasLength(1));
    expect(repo.llamadas.single.search, 'producto 12');
    expect(provider.items.single.nombre, 'Producto 12');
  });

  test('un filtro vuelve a la página 1 y se manda al servidor', () async {
    await provider.cargar();
    await provider.cargarMas();

    provider.filtrarPorCategoria(1);
    await _soltar();

    expect(repo.llamadas.last.page, 1);
    expect(repo.llamadas.last.categoriaId, 1);
  });

  test('el filtro por estado de stock se aplica localmente', () async {
    await provider.cargar();
    provider.filtrarPorEstado(EstadoStock.agotado);
    expect(provider.filtrados, hasLength(5));
    expect(
      provider.filtrados.every((p) => p.estadoStock == EstadoStock.agotado),
      isTrue,
    );
    provider.filtrarPorEstado(null);
    expect(provider.filtrados, hasLength(10));
  });

  test('una respuesta vieja no pisa a la más nueva', () async {
    repo.retener = true;
    provider.filtrarPorCategoria(1); // consulta 1
    provider.filtrarPorCategoria(null); // consulta 2 (la vigente)

    repo.pendientes[1].complete(); // la nueva responde primero
    await _soltar();
    repo.pendientes[0].complete(); // la vieja llega tarde
    await _soltar();

    expect(provider.filtroCategoriaId, isNull);
    expect(repo.llamadas.last.categoriaId, isNull);
  });

  test(
    'si falla la página siguiente se conserva la lista y se puede reintentar',
    () async {
      await provider.cargar();
      repo.fallo = const AppException('Sin conexión');

      await provider.cargarMas();

      expect(provider.items, hasLength(10)); // la lista sigue ahí
      expect(provider.errorMas, 'Sin conexión');
      expect(provider.cargandoMas, isFalse);
      expect(provider.estadoCarga, EstadoCarga.datos);

      repo.fallo = null;
      await provider.cargarMas();
      expect(provider.items, hasLength(20));
      expect(provider.errorMas, isNull);
    },
  );

  test('crear refresca la lista sin volver al estado "cargando"', () async {
    await provider.cargar();
    final estados = <EstadoCarga>[];
    provider.addListener(() => estados.add(provider.estadoCarga));

    await provider.crear(
      codigo: 'HER-9999',
      nombre: 'Nuevo',
      precio: 10,
      categoriaId: 1,
    );

    expect(provider.total, 26);
    expect(estados, isNotEmpty);
    expect(estados.every((e) => e == EstadoCarga.datos), isTrue);
  });

  test(
    'si eliminar falla (409), la excepción sube y la lista no cambia',
    () async {
      await provider.cargar();
      repo.fallo = const AppException('Hay movimientos', statusCode: 409);

      await expectLater(
        provider.eliminar(1),
        throwsA(isA<AppException>().having((e) => e.statusCode, 'código', 409)),
      );
      expect(provider.items, hasLength(10));
    },
  );

  test('obtenerPorId responde 404 como AppException', () async {
    expect((await provider.obtenerPorId(3)).nombre, 'Producto 3');
    await expectLater(
      provider.obtenerPorId(999),
      throwsA(isA<AppException>().having((e) => e.statusCode, 'código', 404)),
    );
  });

  test('no notifica si se destruye mientras carga', () async {
    final otro = ProductosProvider(repo, limite: 10);
    final carga = otro.cargar();
    otro.dispose();
    await expectLater(carga, completes);
  });
}

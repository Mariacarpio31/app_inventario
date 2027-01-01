import 'package:flutter_test/flutter_test.dart';
import 'package:inventarios_app/core/errors/app_exception.dart';
import 'package:inventarios_app/data/models/categoria.dart';
import 'package:inventarios_app/data/repositories/categorias_repository.dart';
import 'package:inventarios_app/state/carga_notifier.dart';
import 'package:inventarios_app/state/categorias_provider.dart';

/// Repositorio falso, en memoria y sin esperas: prueba el provider solo.
class RepoFalso implements CategoriasRepository {
  final datos = <Categoria>[
    const Categoria(id: 1, nombre: 'Herramientas', descripcion: 'Manuales'),
  ];
  AppException? fallo;
  int _id = 10;

  void _revisar() {
    if (fallo != null) throw fallo!;
  }

  @override
  Future<List<Categoria>> listar() async {
    _revisar();
    return List.of(datos);
  }

  @override
  Future<Categoria> crear({required String nombre, String? descripcion}) async {
    _revisar();
    final c = Categoria(id: _id++, nombre: nombre, descripcion: descripcion);
    datos.add(c);
    return c;
  }

  @override
  Future<Categoria> actualizar(
    int id, {
    required String nombre,
    String? descripcion,
  }) async {
    _revisar();
    final i = datos.indexWhere((c) => c.id == id);
    return datos[i] = Categoria(
      id: id,
      nombre: nombre,
      descripcion: descripcion,
    );
  }

  @override
  Future<void> eliminar(int id) async {
    _revisar();
    datos.removeWhere((c) => c.id == id);
  }
}

void main() {
  late RepoFalso repo;
  late CategoriasProvider provider;

  setUp(() async {
    repo = RepoFalso();
    provider = CategoriasProvider(repo);
    await provider.cargar();
  });

  test('crear agrega la categoría sin volver al estado "cargando"', () async {
    final estados = <EstadoCarga>[];
    provider.addListener(() => estados.add(provider.estadoCarga));

    await provider.crear(nombre: 'Plomería', descripcion: 'Tubos');

    expect(provider.items.map((c) => c.nombre), ['Herramientas', 'Plomería']);
    // La lista nunca se reemplazó por skeletons: siempre "datos".
    expect(estados, isNotEmpty);
    expect(estados.every((e) => e == EstadoCarga.datos), isTrue);
  });

  test('actualizar cambia el nombre de la categoría', () async {
    await provider.actualizar(1, nombre: 'Herramientas y más');

    expect(provider.porId(1)!.nombre, 'Herramientas y más');
  });

  test('eliminar quita la categoría de la lista', () async {
    await provider.eliminar(1);

    expect(provider.items, isEmpty);
  });

  test(
    'si eliminar falla (409), la excepción sube y la lista no cambia',
    () async {
      repo.fallo = const AppException('No se puede eliminar', statusCode: 409);

      await expectLater(
        provider.eliminar(1),
        throwsA(isA<AppException>().having((e) => e.statusCode, 'código', 409)),
      );

      expect(provider.items.length, 1);
      expect(provider.estadoCarga, EstadoCarga.datos);
    },
  );

  test('porId devuelve la categoría o null', () {
    expect(provider.porId(1)!.nombre, 'Herramientas');
    expect(provider.porId(99), isNull);
    expect(provider.porId(null), isNull);
  });
}

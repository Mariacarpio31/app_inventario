import 'package:dio/dio.dart';

import '../../core/errors/app_exception.dart';
import '../../core/network/api_errors.dart';
import '../mock/demo_settings.dart';
import '../mock/mock_data.dart';
import '../models/categoria.dart';
import '../models/pagina.dart';
import '../models/producto.dart';
import 'simulated_network.dart';

/// Contrato: el listado es PAGINADO y filtra en el servidor; se pide una
/// página a la vez. De dónde vienen los datos no le importa a quien los pide.
abstract class ProductosRepository {
  Future<Pagina<Producto>> listar({
    int page = 1,
    int limit = 10,
    String? search,
    int? categoriaId,
  });
  Future<Producto> obtener(int id);
  Future<Producto> crear({
    required String codigo,
    required String nombre,
    String? descripcion,
    required double precio,
    int? stockMinimo,
    required int categoriaId,
  });
  Future<Producto> actualizar(
    int id, {
    required String codigo,
    required String nombre,
    String? descripcion,
    required double precio,
    int? stockMinimo,
    required int categoriaId,
  });
  Future<void> eliminar(int id);
}

/// Implementación real: habla con la API de Inventarios usando Dio.
class ApiProductosRepository implements ProductosRepository {
  ApiProductosRepository(this._dio);

  final Dio _dio;

  @override
  Future<Pagina<Producto>> listar({
    int page = 1,
    int limit = 10,
    String? search,
    int? categoriaId,
  }) => llamarApi(() async {
    final r = await _dio.get<Map<String, dynamic>>(
      '/productos',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'categoriaId': ?categoriaId,
      },
    );
    return Pagina.fromJson(r.data!, Producto.fromJson);
  });

  @override
  Future<Producto> obtener(int id) => llamarApi(() async {
    final r = await _dio.get<Map<String, dynamic>>('/productos/$id');
    return Producto.fromJson(r.data!);
  });

  @override
  Future<Producto> crear({
    required String codigo,
    required String nombre,
    String? descripcion,
    required double precio,
    int? stockMinimo,
    required int categoriaId,
  }) => llamarApi(() async {
    final r = await _dio.post<Map<String, dynamic>>(
      '/productos',
      data: _cuerpo(
        codigo,
        nombre,
        descripcion,
        precio,
        stockMinimo,
        categoriaId,
      ),
    );
    return Producto.fromJson(r.data!);
  });

  @override
  Future<Producto> actualizar(
    int id, {
    required String codigo,
    required String nombre,
    String? descripcion,
    required double precio,
    int? stockMinimo,
    required int categoriaId,
  }) => llamarApi(() async {
    final r = await _dio.patch<Map<String, dynamic>>(
      '/productos/$id',
      data: _cuerpo(
        codigo,
        nombre,
        descripcion,
        precio,
        stockMinimo,
        categoriaId,
      ),
    );
    return Producto.fromJson(r.data!);
  });

  @override
  Future<void> eliminar(int id) =>
      llamarApi(() => _dio.delete<dynamic>('/productos/$id'));

  /// El cuerpo que espera la API (`CreateProductoDto`). NO lleva `stock`:
  /// el stock solo cambia mediante movimientos (clase 8).
  Map<String, dynamic> _cuerpo(
    String codigo,
    String nombre,
    String? descripcion,
    double precio,
    int? stockMinimo,
    int categoriaId,
  ) => {
    'codigo': codigo.trim(),
    'nombre': nombre.trim(),
    if (descripcion != null && descripcion.trim().isNotEmpty)
      'descripcion': descripcion.trim(),
    'precio': precio,
    'stockMinimo': ?stockMinimo,
    'categoriaId': categoriaId,
  };
}

/// Implementación con datos falsos. Se porta como la API: filtra, pagina y
/// responde 404 y 409 en los mismos casos. Sirve sin API y en las pruebas.
class MockProductosRepository implements ProductosRepository {
  MockProductosRepository(this._demo);

  final DemoSettings _demo;
  final List<Producto> _datos = [...productosMock];
  int _siguienteId = 100;

  @override
  Future<Pagina<Producto>> listar({
    int page = 1,
    int limit = 10,
    String? search,
    int? categoriaId,
  }) => simularRed(_demo, () {
    final q = (search ?? '').trim().toLowerCase();
    final coinciden = _datos.where((p) {
      return (categoriaId == null || p.categoria.id == categoriaId) &&
          (q.isEmpty ||
              p.nombre.toLowerCase().contains(q) ||
              p.codigo.toLowerCase().contains(q));
    }).toList();
    final inicio = (page - 1) * limit;
    return Pagina(
      items: coinciden.skip(inicio).take(limit).toList(),
      total: coinciden.length,
      pagina: page,
      limite: limit,
      totalPaginas: (coinciden.length / limit).ceil(),
    );
  });

  @override
  Future<Producto> obtener(int id) => simularRed(_demo, () => _buscar(id));

  @override
  Future<Producto> crear({
    required String codigo,
    required String nombre,
    String? descripcion,
    required double precio,
    int? stockMinimo,
    required int categoriaId,
  }) => simularRed(_demo, () {
    _validarUnico(codigo);
    final p = Producto(
      id: _siguienteId++,
      codigo: codigo.trim(),
      nombre: nombre.trim(),
      descripcion: descripcion?.trim(),
      precio: precio,
      stock: 0,
      stockMinimo: stockMinimo ?? 0,
      categoria: _categoria(categoriaId),
    );
    _datos.add(p);
    return p;
  });

  @override
  Future<Producto> actualizar(
    int id, {
    required String codigo,
    required String nombre,
    String? descripcion,
    required double precio,
    int? stockMinimo,
    required int categoriaId,
  }) => simularRed(_demo, () {
    final actual = _buscar(id);
    _validarUnico(codigo, ignorarId: id);
    final p = Producto(
      id: id,
      codigo: codigo.trim(),
      nombre: nombre.trim(),
      descripcion: descripcion?.trim(),
      precio: precio,
      stock: actual.stock, // El stock no se edita.
      stockMinimo: stockMinimo ?? actual.stockMinimo,
      categoria: _categoria(categoriaId),
    );
    _datos[_datos.indexOf(actual)] = p;
    return p;
  });

  @override
  Future<void> eliminar(int id) => simularRed(_demo, () {
    _buscar(id);
    // Igual que la API: un producto con movimientos no se borra (409).
    if (movimientosMock.any((m) => m.producto.id == id)) {
      throw const AppException(
        'Operación no permitida: hay registros relacionados o la '
        'referencia no existe',
        statusCode: 409,
      );
    }
    _datos.removeWhere((p) => p.id == id);
  });

  Producto _buscar(int id) => _datos.firstWhere(
    (p) => p.id == id,
    orElse: () =>
        throw AppException('El producto $id no existe', statusCode: 404),
  );

  void _validarUnico(String codigo, {int? ignorarId}) {
    final repetido = _datos.any(
      (p) => p.codigo == codigo.trim() && p.id != ignorarId,
    );
    if (repetido) {
      throw const AppException(
        'Ya existe un registro con ese valor único',
        statusCode: 409,
      );
    }
  }

  Categoria _categoria(int id) => categoriasMock.firstWhere(
    (c) => c.id == id,
    orElse: () => throw const AppException(
      'Operación no permitida: hay registros relacionados o la '
      'referencia no existe',
      statusCode: 409,
    ),
  );
}

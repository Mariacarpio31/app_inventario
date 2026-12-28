import 'dart:async';

import '../core/errors/app_exception.dart';
import '../data/models/enums.dart';
import '../data/models/pagina.dart';
import '../data/models/producto.dart';
import '../data/repositories/productos_repository.dart';
import 'carga_notifier.dart';

/// Lista de productos PAGINADA: la búsqueda y el filtro por categoría los
/// hace la API, y las páginas siguientes se piden al llegar al final de la
/// lista. El filtro por estado de stock se aplica sobre lo ya cargado porque
/// la API no tiene un parámetro `estado`.
class ProductosProvider extends CargaNotifier<Producto> {
  ProductosProvider(
    this._repo, {
    this.limite = 10,
    this.espera = const Duration(milliseconds: 400),
  });

  final ProductosRepository _repo;

  /// Cuántos productos se piden por página.
  final int limite;

  /// Cuánto se espera, sin que la persona escriba, antes de buscar.
  final Duration espera;

  String _busqueda = '';
  EstadoStock? _filtroEstado; // null = Todos (filtro local)
  int? _filtroCategoriaId; // null = Todas (filtro del servidor)
  int _pagina = 1;
  int _total = 0;
  bool _hayMas = false;
  bool _cargandoMas = false;
  String? _errorMas;
  int _consulta = 0;
  Timer? _temporizador;

  String get busqueda => _busqueda;
  String get query => _busqueda;
  EstadoStock? get filtroEstado => _filtroEstado;
  int? get filtroCategoriaId => _filtroCategoriaId;

  /// Cuántos productos hay en total con la búsqueda y el filtro actuales.
  int get total => _total;
  bool get hayMas => _hayMas;
  bool get cargandoMas => _cargandoMas;
  String? get errorMas => _errorMas;

  /// Productos ya cargados que cumplen el filtro local de estado.
  List<Producto> get filtrados => _filtroEstado == null
      ? items
      : items.where((p) => p.estadoStock == _filtroEstado).toList();

  Future<Pagina<Producto>> _consultar(int pagina) => _repo.listar(
    page: pagina,
    limit: limite,
    search: _busqueda,
    categoriaId: _filtroCategoriaId,
  );

  @override
  Future<List<Producto>> obtener() async => (await _consultar(1)).items;

  /// Pide la PRIMERA página con la búsqueda y los filtros actuales.
  /// Cada llamada es una "consulta" nueva: si llega una respuesta de una
  /// consulta anterior (porque el usuario siguió escribiendo), se ignora.
  @override
  Future<void> cargar({bool silencioso = false}) async {
    final mia = ++_consulta;
    _cargandoMas = false;
    _errorMas = null;
    if (!silencioso) mostrarCargando();
    try {
      final r = await _consultar(1);
      if (mia != _consulta) return; // llegó tarde
      _pagina = r.pagina;
      _total = r.total;
      _hayMas = r.hayMas;
      mostrarDatos(r.items);
    } on AppException catch (e) {
      if (mia == _consulta) mostrarError(e.message);
    } catch (_) {
      if (mia == _consulta) mostrarError('Ocurrió un error inesperado.');
    }
  }

  /// Pide la página siguiente y la agrega al final. No hace nada si ya está
  /// cargando, si no hay más páginas o si la lista aún no tiene datos.
  Future<void> cargarMas() async {
    if (!_hayMas || _cargandoMas || estadoCarga != EstadoCarga.datos) return;
    final mia = _consulta;
    _cargandoMas = true;
    _errorMas = null;
    notificar();
    try {
      final r = await _consultar(_pagina + 1);
      if (mia != _consulta) return; // cambió la búsqueda mientras esperábamos
      _pagina = r.pagina;
      _total = r.total;
      _hayMas = r.hayMas;
      _cargandoMas = false;
      mostrarDatos([...items, ...r.items]);
    } on AppException catch (e) {
      if (mia == _consulta) _terminarConError(e.message);
    } catch (_) {
      if (mia == _consulta) _terminarConError('Ocurrió un error inesperado.');
    }
  }

  void _terminarConError(String mensaje) {
    _cargandoMas = false;
    _errorMas = mensaje; // la lista que ya se ve se conserva
    notificar();
  }

  /// Búsqueda con espera: se consulta cuando la persona deja de escribir,
  /// no en cada letra.
  void buscar(String texto) {
    _busqueda = texto.trim();
    _temporizador?.cancel();
    _temporizador = Timer(espera, cargar);
  }

  /// El estado de stock se filtra en memoria (la API no lo filtra).
  void filtrarPorEstado(EstadoStock? estado) {
    _filtroEstado = estado;
    notificar();
  }

  void filtrarPorCategoria(int? categoriaId) {
    _filtroCategoriaId = categoriaId;
    _temporizador?.cancel();
    cargar();
  }

  Producto? porId(int? id) {
    for (final p in items) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Un producto por su id, directo de la API (el detalle y el formulario no
  /// dependen de que esté en las páginas ya cargadas).
  /// Lanza AppException (por ejemplo 404 si no existe).
  Future<Producto> obtenerPorId(int id) => _repo.obtener(id);

  // Si el repositorio falla lanza una AppException: la pantalla decide cómo
  // mostrarla. Si sale bien, se refresca la primera página sin skeletons.

  Future<void> crear({
    required String codigo,
    required String nombre,
    String? descripcion,
    required double precio,
    int? stockMinimo,
    required int categoriaId,
  }) async {
    await _repo.crear(
      codigo: codigo,
      nombre: nombre,
      descripcion: descripcion,
      precio: precio,
      stockMinimo: stockMinimo,
      categoriaId: categoriaId,
    );
    await cargar(silencioso: true);
  }

  Future<void> actualizar(
    int id, {
    required String codigo,
    required String nombre,
    String? descripcion,
    required double precio,
    int? stockMinimo,
    required int categoriaId,
  }) async {
    await _repo.actualizar(
      id,
      codigo: codigo,
      nombre: nombre,
      descripcion: descripcion,
      precio: precio,
      stockMinimo: stockMinimo,
      categoriaId: categoriaId,
    );
    await cargar(silencioso: true);
  }

  Future<void> eliminar(int id) async {
    await _repo.eliminar(id);
    await cargar(silencioso: true);
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }
}

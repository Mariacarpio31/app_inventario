import 'package:flutter/foundation.dart';

import '../core/errors/app_exception.dart';

enum EstadoCarga { cargando, datos, error }

/// Base de los providers que cargan una lista. Resuelve una sola vez el
/// patrón cargando → datos / error que se repite en cada pantalla.
abstract class CargaNotifier<T> extends ChangeNotifier {
  EstadoCarga _estadoCarga = EstadoCarga.cargando;
  List<T> _items = const [];
  String? _error;
  bool _disposed = false;

  EstadoCarga get estadoCarga => _estadoCarga;
  List<T> get items => _items;
  String? get error => _error;

  /// Cada provider dice de dónde salen sus datos.
  Future<List<T>> obtener();

  /// Pide los datos. Con [silencioso] la lista actual sigue a la vista (no
  /// vuelven los skeletons): se usa para refrescar después de crear, editar
  /// o eliminar.
  Future<void> cargar({bool silencioso = false}) async {
    if (!silencioso) mostrarCargando();
    try {
      mostrarDatos(await obtener());
    } on AppException catch (e) {
      mostrarError(e.message);
    } catch (_) {
      mostrarError('Ocurrió un error inesperado.');
    }
  }

  // Los tres estados, por separado, para los providers que manejan su propia
  // carga (como la lista paginada de productos). Todos avisan a los widgets.

  @protected
  void mostrarCargando() {
    _estadoCarga = EstadoCarga.cargando;
    _error = null;
    notificar();
  }

  @protected
  void mostrarDatos(List<T> items) {
    _items = items;
    _error = null;
    _estadoCarga = EstadoCarga.datos;
    notificar();
  }

  @protected
  void mostrarError(String mensaje) {
    _error = mensaje;
    _estadoCarga = EstadoCarga.error;
    notificar();
  }

  /// `notifyListeners`, pero sin avisar si la pantalla ya se cerró mientras
  /// esperábamos la respuesta.
  @protected
  void notificar() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

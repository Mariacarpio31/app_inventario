import 'package:flutter/foundation.dart';

import '../core/errors/app_exception.dart';
import '../data/models/enums.dart';
import '../data/models/usuario.dart';
import '../data/repositories/auth_repository.dart';
import '../data/storage/token_storage.dart';

enum EstadoSesion { verificando, sinSesion, conSesion }

/// La sesión de toda la app. El router la escucha para decidir qué pantalla
/// se puede ver y las pantallas la leen para saber el rol.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repo, this._storage);

  final AuthRepository _repo;
  final TokenStorage _storage;

  static const _vencida = 'Tu sesión venció. Inicia sesión de nuevo.';

  EstadoSesion _estado = EstadoSesion.verificando;
  Usuario? _usuario;
  String? _error;
  bool _ocupado = false;
  int _sesion = 0;

  EstadoSesion get estado => _estado;
  Usuario? get usuario => _usuario;
  String? get error => _error;

  /// `true` mientras se espera a la API (para bloquear el botón).
  bool get ocupado => _ocupado;
  bool get esAdmin => _usuario?.rol == Rol.admin;

  /// Sube en cada sesión nueva: con él se descartan los datos de la anterior.
  int get sesion => _sesion;

  /// Al abrir la app: si hay un token guardado y todavía sirve, se entra.
  Future<void> restaurar() async {
    try {
      if (await _storage.leer() == null) {
        _estado = EstadoSesion.sinSesion;
      } else {
        _entrar(await _repo.perfil());
      }
    } on AppException catch (e) {
      // Solo un 401 borra el token: sin internet se conserva para otro día.
      if (e.statusCode == 401) await _storage.borrar();
      _estado = EstadoSesion.sinSesion;
      _error = e.statusCode == 401 ? _vencida : e.message;
    } catch (_) {
      _estado = EstadoSesion.sinSesion;
    }
    notifyListeners();
  }

  /// `true` si entró. Si no, [error] dice por qué.
  Future<bool> iniciarSesion(String email, String password) =>
      _intentar(() async {
        await _storage.guardar(await _repo.login(email, password));
        _entrar(await _repo.perfil());
      });

  /// Crea la cuenta y entra con ella.
  Future<bool> registrar({
    required String nombre,
    required String email,
    required String password,
  }) => _intentar(() async {
    await _repo.registrar(nombre: nombre, email: email, password: password);
    await _storage.guardar(await _repo.login(email, password));
    _entrar(await _repo.perfil());
  });

  Future<void> cerrarSesion() => _salir(null);

  /// La llama Dio cuando la API responde 401 con la sesión abierta.
  Future<void> sesionVencida() async {
    if (_estado == EstadoSesion.conSesion) await _salir(_vencida);
  }

  void _entrar(Usuario usuario) {
    _usuario = usuario;
    _estado = EstadoSesion.conSesion;
    _error = null;
    _sesion++;
  }

  Future<void> _salir(String? aviso) async {
    // Primero se cambia el estado: así dos 401 seguidos salen una sola vez.
    _estado = EstadoSesion.sinSesion;
    _usuario = null;
    _error = aviso;
    notifyListeners();
    await _storage.borrar();
  }

  Future<bool> _intentar(Future<void> Function() accion) async {
    _ocupado = true;
    _error = null;
    notifyListeners();
    try {
      await accion();
      return true;
    } on AppException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Ocurrió un error inesperado.';
    } finally {
      _ocupado = false;
      notifyListeners();
    }
    return false;
  }
}

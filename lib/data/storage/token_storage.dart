import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Dónde se guarda el token. Con un contrato, las pruebas usan la memoria y la
/// app usa el almacén cifrado del sistema.
abstract class TokenStorage {
  Future<String?> leer();
  Future<void> guardar(String token);
  Future<void> borrar();
}

/// Almacén cifrado del sistema (Keystore en Android, Keychain en iOS...).
/// El token NUNCA va en texto plano ni en SharedPreferences.
class SecureTokenStorage implements TokenStorage {
  static const _clave = 'token';
  final _almacen = const FlutterSecureStorage();

  @override
  Future<String?> leer() => _almacen.read(key: _clave);

  @override
  Future<void> guardar(String token) =>
      _almacen.write(key: _clave, value: token);

  @override
  Future<void> borrar() => _almacen.delete(key: _clave);
}

/// Solo en memoria: para las pruebas. Se pierde al cerrar la app.
class MemoriaTokenStorage implements TokenStorage {
  MemoriaTokenStorage([this._token]);

  String? _token;

  @override
  Future<String?> leer() async => _token;

  @override
  Future<void> guardar(String token) async => _token = token;

  @override
  Future<void> borrar() async => _token = null;
}

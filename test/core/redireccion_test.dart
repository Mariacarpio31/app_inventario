import 'package:flutter_test/flutter_test.dart';
import 'package:inventarios_app/core/router/redireccion.dart';
import 'package:inventarios_app/state/auth_provider.dart';

void main() {
  String? ir(EstadoSesion estado, String ruta, {bool admin = false}) =>
      redirigir(estado: estado, esAdmin: admin, ruta: ruta);

  test('mientras se verifica, todo espera en /splash', () {
    expect(ir(EstadoSesion.verificando, '/productos'), '/splash');
    expect(ir(EstadoSesion.verificando, '/splash'), isNull);
  });

  test('sin sesión solo se ven login y registro', () {
    expect(ir(EstadoSesion.sinSesion, '/productos/3'), '/login');
    expect(ir(EstadoSesion.sinSesion, '/perfil'), '/login');
    expect(ir(EstadoSesion.sinSesion, '/login'), isNull);
    expect(ir(EstadoSesion.sinSesion, '/registro'), isNull);
  });

  test('con sesión no se vuelve al login', () {
    expect(ir(EstadoSesion.conSesion, '/login'), '/productos');
    expect(ir(EstadoSesion.conSesion, '/splash'), '/productos');
    expect(ir(EstadoSesion.conSesion, '/categorias'), isNull);
  });

  test('las rutas de crear y editar son solo de ADMIN', () {
    for (final ruta in [
      '/productos/nuevo',
      '/productos/3/editar',
      '/categorias/nueva',
      '/categorias/2/editar',
    ]) {
      expect(ir(EstadoSesion.conSesion, ruta), '/productos', reason: ruta);
      expect(ir(EstadoSesion.conSesion, ruta, admin: true), isNull);
    }
  });
}

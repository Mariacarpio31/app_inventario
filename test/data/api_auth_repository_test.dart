import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventarios_app/core/errors/app_exception.dart';
import 'package:inventarios_app/core/network/api_client.dart';
import 'package:inventarios_app/data/models/enums.dart';
import 'package:inventarios_app/data/repositories/auth_repository.dart';

import '../helpers/api_falsa.dart';

void main() {
  late ApiFalsa api;
  var noAutorizado = 0;
  String? token;
  late ApiAuthRepository repo;

  setUp(() async {
    api = ApiFalsa();
    await api.iniciar();
    noAutorizado = 0;
    token = null;
    repo = ApiAuthRepository(
      crearDio(
        baseUrl: api.url,
        leerToken: () async => token,
        onNoAutorizado: () => noAutorizado++,
      ),
    );
  });
  tearDown(() => api.cerrar());

  Future<AppException> falloDe(Future<Object?> Function() llamada) async {
    try {
      await llamada();
    } on AppException catch (e) {
      return e;
    }
    fail('Se esperaba una AppException');
  }

  test('login manda correo y clave y devuelve el token', () async {
    api.responder = (r, _) => json(r, 201, {'accessToken': 'abc.def'});

    expect(await repo.login(' ana@x.com ', 'secreta1'), 'abc.def');

    final p = api.recibidas.single;
    expect(p.metodo, 'POST');
    expect(p.ruta, '/auth/login');
    expect(jsonDecode(p.cuerpo), {
      'email': 'ana@x.com',
      'password': 'secreta1',
    });
    expect(p.auth, isNull); // todavía no hay token
  });

  test('un 401 en el login significa credenciales incorrectas', () async {
    api.responder = (r, _) =>
        json(r, 401, {'statusCode': 401, 'message': 'Credenciales inválidas'});
    final e = await falloDe(() => repo.login('a@x.com', 'mala'));
    expect(e.message, 'Correo o contraseña incorrectos.');
    // El interceptor avisa de todo 401, pero AuthProvider.sesionVencida()
    // solo actúa si ya había una sesión abierta.
  });

  test('con token guardado va el Bearer y perfil lee el usuario', () async {
    token = 'abc.def';
    api.responder = (r, _) =>
        json(r, 200, {'sub': 7, 'email': 'ana@x.com', 'rol': 'BODEGUERO'});

    final u = await repo.perfil();

    expect(u.id, 7);
    expect(u.rol, Rol.bodeguero);
    expect(api.recibidas.single.auth, 'Bearer abc.def');
    expect(noAutorizado, 0);
  });

  test('un rol desconocido se trata como bodeguero', () async {
    token = 'abc.def';
    api.responder = (r, _) =>
        json(r, 200, {'sub': 7, 'email': 'ana@x.com', 'rol': 'OTRO'});
    expect((await repo.perfil()).rol, Rol.bodeguero);
  });

  test('un 401 con la sesión abierta avisa que venció', () async {
    token = 'viejo';
    api.responder = (r, _) => json(r, 401, {
      'statusCode': 401,
      'message': 'Token inválido o vencido',
    });
    final e = await falloDe(repo.perfil);
    expect(e.statusCode, 401);
    expect(noAutorizado, 1);
  });

  test('registro repetido (409) y demasiados intentos (429)', () async {
    api.responder = (r, _) => json(r, 409, {
      'statusCode': 409,
      'message': 'Ya existe un registro con ese valor único',
    });
    final repetido = await falloDe(
      () => repo.registrar(
        nombre: 'Ana',
        email: 'ana@x.com',
        password: '12345678',
      ),
    );
    expect(repetido.message, 'Ese correo ya está registrado.');

    api.responder = (r, _) => json(r, 429, {
      'statusCode': 429,
      'message': 'ThrottlerException: Too Many Requests',
    });
    final muchos = await falloDe(() => repo.login('a@x.com', 'x'));
    expect(muchos.message, contains('Demasiados intentos'));
  });
}

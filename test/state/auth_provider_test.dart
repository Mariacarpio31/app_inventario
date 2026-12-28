import 'package:flutter_test/flutter_test.dart';
import 'package:inventarios_app/data/mock/demo_settings.dart';
import 'package:inventarios_app/data/repositories/auth_repository.dart';
import 'package:inventarios_app/data/storage/token_storage.dart';
import 'package:inventarios_app/state/auth_provider.dart';

void main() {
  AuthProvider crear(MemoriaTokenStorage storage, [DemoSettings? demo]) =>
      AuthProvider(
        MockAuthRepository(demo ?? DemoSettings(), storage),
        storage,
      );

  test('sin token guardado no hay sesión', () async {
    final auth = crear(MemoriaTokenStorage());
    expect(auth.estado, EstadoSesion.verificando);
    await auth.restaurar();
    expect(auth.estado, EstadoSesion.sinSesion);
    expect(auth.error, isNull);
  });

  test('con un token que sirve, la sesión se restaura', () async {
    final auth = crear(MemoriaTokenStorage('demo:bodega@inventarios.com'));
    await auth.restaurar();
    expect(auth.estado, EstadoSesion.conSesion);
    expect(auth.esAdmin, isFalse);
  });

  test('un token vencido se borra', () async {
    final storage = MemoriaTokenStorage('demo:nadie@inventarios.com');
    final auth = crear(storage);
    await auth.restaurar();
    expect(auth.estado, EstadoSesion.sinSesion);
    expect(auth.error, contains('venció'));
    expect(await storage.leer(), isNull);
  });

  test('sin conexión el token se conserva para otro momento', () async {
    final storage = MemoriaTokenStorage('demo:admin@inventarios.com');
    final demo = DemoSettings()..simularError = true;
    final auth = crear(storage, demo);
    await auth.restaurar();
    expect(auth.estado, EstadoSesion.sinSesion);
    expect(await storage.leer(), isNotNull);
  });

  test(
    'iniciar sesión guarda el token; una clave mala no guarda nada',
    () async {
      final storage = MemoriaTokenStorage();
      final auth = crear(storage);

      expect(
        await auth.iniciarSesion('admin@inventarios.com', 'mala'),
        isFalse,
      );
      expect(auth.error, 'Correo o contraseña incorrectos.');
      expect(await storage.leer(), isNull);

      expect(
        await auth.iniciarSesion('admin@inventarios.com', 'Admin1234'),
        isTrue,
      );
      expect(auth.esAdmin, isTrue);
      expect(auth.ocupado, isFalse);
      expect(await storage.leer(), isNotNull);
    },
  );

  test('registrar crea un bodeguero; un correo repetido se explica', () async {
    final auth = crear(MemoriaTokenStorage());
    expect(
      await auth.registrar(
        nombre: 'Ana',
        email: 'admin@inventarios.com',
        password: '12345678',
      ),
      isFalse,
    );
    expect(auth.error, 'Ese correo ya está registrado.');

    expect(
      await auth.registrar(
        nombre: 'Ana',
        email: 'nuevo@inventarios.com',
        password: '12345678',
      ),
      isTrue,
    );
    expect(auth.usuario!.email, 'nuevo@inventarios.com');
    expect(auth.esAdmin, isFalse);
  });

  test('la sesión vencida sale una sola vez, borra el token y avisa', () async {
    final storage = MemoriaTokenStorage();
    final auth = crear(storage);
    await auth.iniciarSesion('admin@inventarios.com', 'Admin1234');
    final sesion = auth.sesion;
    var avisos = 0;
    auth.addListener(() => avisos++);

    // Dos peticiones que reciben 401 casi a la vez.
    await Future.wait([auth.sesionVencida(), auth.sesionVencida()]);

    expect(avisos, 1);
    expect(auth.estado, EstadoSesion.sinSesion);
    expect(auth.error, contains('venció'));
    expect(await storage.leer(), isNull);
    expect(auth.sesion, sesion); // la siguiente sesión será otra
  });
}

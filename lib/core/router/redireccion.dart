import '../../state/auth_provider.dart';

/// Quién puede ver qué. Devuelve a dónde mandar a la persona, o `null` para
/// dejarla donde está. Es una función sin widgets: se prueba sola.
String? redirigir({
  required EstadoSesion estado,
  required bool esAdmin,
  required String ruta,
}) {
  if (estado == EstadoSesion.verificando) {
    return ruta == '/splash' ? null : '/splash';
  }
  final publica = ruta == '/login' || ruta == '/registro';
  if (estado == EstadoSesion.sinSesion) return publica ? null : '/login';
  if (publica || ruta == '/splash') return '/productos';
  final soloAdmin =
      ruta.endsWith('/nuevo') ||
      ruta.endsWith('/nueva') ||
      ruta.endsWith('/editar');
  return soloAdmin && !esAdmin ? '/productos' : null;
}

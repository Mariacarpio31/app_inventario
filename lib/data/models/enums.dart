// Mismos valores que los enums de la API de Inventarios.
// `api` es el texto que viaja en el JSON; `label` es el que ve el usuario.

enum EstadoStock {
  disponible('DISPONIBLE', 'Disponible'),
  bajo('BAJO', 'Stock bajo'),
  agotado('AGOTADO', 'Agotado');

  const EstadoStock(this.api, this.label);
  final String api;
  final String label;

  /// Convierte el texto de la API ("AGOTADO") en el valor del enum.
  static EstadoStock desdeApi(String valor) =>
      values.firstWhere((e) => e.api == valor);
}

/// Los roles de la API. El rol decide qué botones se ven; quien de verdad
/// prohíbe es el servidor (403).
enum Rol {
  admin('ADMIN', 'ADMIN'),
  bodeguero('BODEGUERO', 'BODEGUERO');

  const Rol(this.api, this.label);
  final String api;
  final String label;

  /// Un rol desconocido se trata como el de menos permisos.
  static Rol desdeApi(String valor) =>
      values.firstWhere((r) => r.api == valor, orElse: () => bodeguero);
}

enum TipoMovimiento {
  entrada('ENTRADA', 'Entrada'),
  salida('SALIDA', 'Salida');

  const TipoMovimiento(this.api, this.label);
  final String api;
  final String label;

  static TipoMovimiento desdeApi(String valor) =>
      values.firstWhere((e) => e.api == valor);
}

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

enum TipoMovimiento {
  entrada('ENTRADA', 'Entrada'),
  salida('SALIDA', 'Salida');

  const TipoMovimiento(this.api, this.label);
  final String api;
  final String label;

  static TipoMovimiento desdeApi(String valor) =>
      values.firstWhere((e) => e.api == valor);
}

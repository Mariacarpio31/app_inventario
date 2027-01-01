/// Datos de conexión con la API. Se pasan al ejecutar la app, no se escriben
/// en el código (así no hay URLs ni claves dentro del repositorio):
///
///   flutter run -d chrome \
///     --dart-define=API_BASE_URL=http://localhost:3000
///
/// En el emulador de Android `localhost` es el propio emulador: la API de tu
/// computador se ve como `http://10.0.2.2:3000`.
abstract final class ApiConfig {
  /// Dirección de la API. Vacía = no hay API: se usan los datos falsos.
  static const baseUrl = String.fromEnvironment('API_BASE_URL');

  /// `true` si se indicó una dirección de API.
  static bool get usarApi => baseUrl.isNotEmpty;
}

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api_config.dart';

/// Crea el cliente HTTP de toda la app. Se configura una sola vez, aquí.
///
/// - [leerToken] da el token guardado; si hay, viaja en cada petición.
/// - [onNoAutorizado] se llama cuando la API responde 401.
Dio crearDio({
  String? baseUrl,
  Future<String?> Function()? leerToken,
  void Function()? onNoAutorizado,
  Duration? receiveTimeout,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl ?? ApiConfig.baseUrl,
      // Render gratis "duerme" la API: la primera petición puede tardar
      // cerca de un minuto, así que los tiempos de espera son largos.
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: receiveTimeout ?? const Duration(seconds: 90),
      headers: {'Accept': 'application/json'},
    ),
  );

  // Un interceptor se ejecuta en TODAS las peticiones: aquí se agrega el token
  // y aquí se detecta la sesión vencida.
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        try {
          final jwt = await leerToken?.call();
          if (jwt != null && jwt.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $jwt';
          }
        } catch (_) {
          // Si el almacén falla, la petición sale sin token y la API dirá 401.
        }
        handler.next(options);
      },
      onError: (error, handler) {
        if (error.response?.statusCode == 401) onNoAutorizado?.call();
        handler.next(error);
      },
    ),
  );

  // Registro en la consola solo en desarrollo. Sin cabeceras: ahí va el token.
  if (kDebugMode) {
    dio.interceptors.add(
      LogInterceptor(
        requestHeader: false,
        requestBody: true,
        responseHeader: false,
        responseBody: false,
        logPrint: (o) => debugPrint('[dio] $o'),
      ),
    );
  }
  return dio;
}

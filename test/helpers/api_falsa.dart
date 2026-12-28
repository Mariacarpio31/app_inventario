import 'dart:convert';
import 'dart:io';

/// Servidor HTTP de verdad (en tu computador, puerto libre) que imita la API.
/// Así se prueba Dio completo —cabeceras, JSON, códigos y errores— sin
/// depender de internet ni de la base de datos.
class ApiFalsa {
  late final HttpServer _server;
  final recibidas =
      <
        ({
          String metodo,
          String ruta,
          Map<String, String> consulta,
          String? auth,
          String cuerpo,
        })
      >[];

  /// Lo que responde el servidor; cada prueba lo cambia.
  Future<void> Function(HttpRequest r, String cuerpo) responder = (
    r,
    _,
  ) async => json(r, 404, {'statusCode': 404, 'message': 'Sin ruta'});

  String get url => 'http://127.0.0.1:${_server.port}';

  Future<void> iniciar() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen((r) async {
      final cuerpo = await utf8.decoder.bind(r).join();
      recibidas.add((
        metodo: r.method,
        ruta: r.uri.path,
        consulta: r.uri.queryParameters,
        auth: r.headers.value('authorization'),
        cuerpo: cuerpo,
      ));
      await responder(r, cuerpo);
      await r.response.close();
    });
  }

  Future<void> cerrar() => _server.close(force: true);
}

Future<void> json(HttpRequest r, int status, Object cuerpo) async {
  r.response
    ..statusCode = status
    ..headers.contentType = ContentType.json
    ..write(jsonEncode(cuerpo));
}

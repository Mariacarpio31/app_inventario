import '../../core/errors/app_exception.dart';
import '../mock/demo_settings.dart';

/// Imita una llamada a la red: tarda un poco y puede fallar.
/// Sirve solo para los repositorios falsos; los reales usan Dio.
Future<T> simularRed<T>(
  DemoSettings demo,
  T Function() datos, {
  Duration latencia = const Duration(milliseconds: 600),
}) async {
  await Future<void>.delayed(latencia);
  if (demo.simularError) {
    throw const AppException('No pudimos conectar con el servidor.');
  }
  return datos();
}

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../data/mock/demo_settings.dart';
import '../data/repositories/categorias_repository.dart';
import '../data/repositories/movimientos_repository.dart';
import '../data/repositories/productos_repository.dart';
import 'categorias_provider.dart';
import 'movimientos_provider.dart';
import 'productos_provider.dart';

/// Todos los providers de la app, en un solo lugar. El orden importa:
/// cada uno puede leer (`context.read`) los que están antes.
/// Se crean la primera vez que alguien los usa (carga perezosa), así que
/// la carga de cada lista empieza al abrir su pantalla.
class AppProviders extends StatelessWidget {
  const AppProviders({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DemoSettings()),
        // Un solo cliente Dio para toda la app (se crea al usarse por 1.ª vez).
        Provider<Dio>(create: (_) => crearDio(), dispose: (_, d) => d.close()),
        // Repositorios: se piden por su contrato, no por su clase concreta.
        Provider<ProductosRepository>(
          create: (c) => ApiConfig.usarApi
              ? ApiProductosRepository(c.read<Dio>())
              : MockProductosRepository(c.read<DemoSettings>()),
        ),
        // Con API_BASE_URL la app habla con la API; sin ella, usa datos falsos.
        Provider<CategoriasRepository>(
          create: (c) => ApiConfig.usarApi
              ? ApiCategoriasRepository(c.read<Dio>())
              : MockCategoriasRepository(c.read<DemoSettings>()),
        ),
        Provider<MovimientosRepository>(
          create: (c) => MockMovimientosRepository(c.read<DemoSettings>()),
        ),
        ChangeNotifierProvider(
          create: (c) =>
              ProductosProvider(c.read<ProductosRepository>())..cargar(),
        ),
        ChangeNotifierProvider(
          create: (c) =>
              CategoriasProvider(c.read<CategoriasRepository>())..cargar(),
        ),
        ChangeNotifierProvider(
          create: (c) =>
              MovimientosProvider(c.read<MovimientosRepository>())..cargar(),
        ),
      ],
      child: child,
    );
  }
}

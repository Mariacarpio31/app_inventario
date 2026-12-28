import 'package:dio/dio.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/network/api_client.dart';
import 'core/network/api_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/mock/demo_settings.dart';
import 'data/repositories/auth_repository.dart';
import 'data/storage/token_storage.dart';
import 'state/app_providers.dart';
import 'state/auth_provider.dart';

class App extends StatefulWidget {
  const App({super.key, this.tokenStorage});

  /// Las pruebas pasan uno en memoria; la app usa el almacén cifrado.
  final TokenStorage? tokenStorage;

  @override
  State<App> createState() => _AppState();
}

/// Aquí se arma lo que vive tanto como la app: la sesión la necesitan el
/// router (para proteger rutas) y Dio (para el token y el 401).
class _AppState extends State<App> {
  late final DemoSettings _demo = DemoSettings();
  late final TokenStorage _storage =
      widget.tokenStorage ?? SecureTokenStorage();
  late final Dio _dio = crearDio(
    leerToken: _storage.leer,
    onNoAutorizado: () => _auth.sesionVencida(),
  );
  late final AuthProvider _auth = AuthProvider(
    ApiConfig.usarApi
        ? ApiAuthRepository(_dio)
        : MockAuthRepository(_demo, _storage),
    _storage,
  )..restaurar();
  late final GoRouter _router = createRouter(_auth);

  @override
  void dispose() {
    _router.dispose();
    _auth.dispose();
    _dio.close();
    _demo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppProviders(
      demo: _demo,
      dio: _dio,
      auth: _auth,
      child: MaterialApp.router(
        title: 'Inventarios',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        routerConfig: _router,
      ),
    );
  }
}

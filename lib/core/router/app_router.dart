import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../state/auth_provider.dart';
import '../../ui/pages/categoria_form_page.dart';
import '../../ui/pages/categorias_page.dart';
import '../../ui/pages/galeria_page.dart';
import '../../ui/pages/login_page.dart';
import '../../ui/pages/movimientos_page.dart';
import '../../ui/pages/perfil_page.dart';
import '../../ui/pages/producto_detalle_page.dart';
import '../../ui/pages/producto_form_page.dart';
import '../../ui/pages/productos_page.dart';
import '../../ui/pages/registro_page.dart';
import '../../ui/pages/splash_page.dart';
import '../../ui/templates/app_shell.dart';
import 'redireccion.dart';

/// Rutas de la app. Las pantallas de detalle y formulario usan el navegador
/// raíz (`parentNavigatorKey`) para tapar la barra de navegación inferior.
GoRouter createRouter(AuthProvider auth) {
  final rootKey = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: '/splash',
    // Cada vez que la sesión cambia, el router vuelve a preguntar.
    refreshListenable: auth,
    redirect: (_, state) => redirigir(
      estado: auth.estado,
      esAdmin: auth.esAdmin,
      ruta: state.uri.path,
    ),
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/registro', builder: (_, _) => const RegistroPage()),
      GoRoute(path: '/galeria', builder: (_, _) => const GaleriaPage()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/productos',
                builder: (_, _) => const ProductosPage(),
                routes: [
                  // 'nuevo' va antes que ':id' para que no lo capture.
                  GoRoute(
                    path: 'nuevo',
                    parentNavigatorKey: rootKey,
                    builder: (_, _) => const ProductoFormPage(),
                  ),
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: rootKey,
                    builder: (_, s) => ProductoDetallePage(
                      id: int.tryParse(s.pathParameters['id']!),
                    ),
                    routes: [
                      GoRoute(
                        path: 'editar',
                        parentNavigatorKey: rootKey,
                        builder: (_, s) => ProductoFormPage(
                          id: int.tryParse(s.pathParameters['id']!),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/categorias',
                builder: (_, _) => const CategoriasPage(),
                routes: [
                  // 'nueva' va antes que ':id', igual que en productos.
                  GoRoute(
                    path: 'nueva',
                    parentNavigatorKey: rootKey,
                    builder: (_, _) => const CategoriaFormPage(),
                  ),
                  GoRoute(
                    path: ':id/editar',
                    parentNavigatorKey: rootKey,
                    builder: (_, s) => CategoriaFormPage(
                      id: int.tryParse(s.pathParameters['id']!),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/movimientos',
                builder: (_, _) => const MovimientosPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/perfil', builder: (_, _) => const PerfilPage()),
            ],
          ),
        ],
      ),
    ],
  );
}

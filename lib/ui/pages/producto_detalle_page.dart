import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/spacing.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/producto.dart';
import '../../state/auth_provider.dart';
import '../../state/carga_notifier.dart';
import '../../state/movimientos_provider.dart';
import '../../state/productos_provider.dart';
import '../atoms/app_button.dart';
import '../atoms/status_badge.dart';
import '../molecules/app_snack_bar.dart';
import '../organisms/confirm_dialog.dart';
import '../organisms/estado_view.dart';
import '../organisms/movimiento_card.dart';

/// El producto se pide a la API por su id: no depende de que esté en las
/// páginas que ya se cargaron en la lista.
class ProductoDetallePage extends StatefulWidget {
  const ProductoDetallePage({super.key, required this.id});

  final int? id;

  @override
  State<ProductoDetallePage> createState() => _ProductoDetallePageState();
}

class _ProductoDetallePageState extends State<ProductoDetallePage> {
  late Future<Producto> _futuro;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  void _cargar() {
    final id = widget.id;
    _futuro = id == null
        ? Future.error(
            const AppException('El producto no existe', statusCode: 404),
          )
        : context.read<ProductosProvider>().obtenerPorId(id);
  }

  Future<void> _editar(Producto p) async {
    await context.push('/productos/${p.id}/editar');
    if (mounted) setState(_cargar);
  }

  Future<void> _eliminar(Producto p) async {
    final confirmado = await showConfirmDialog(
      context,
      title: '¿Eliminar producto?',
      message: 'Se eliminará «${p.nombre}». Esta acción no se puede deshacer.',
      confirmLabel: 'Eliminar',
      destructive: true,
    );
    if (!confirmado || !mounted) return;
    try {
      await context.read<ProductosProvider>().eliminar(p.id);
      if (!mounted) return;
      showAppSnackBar(context, 'Producto eliminado');
      context.pop();
    } on AppException catch (ex) {
      // Un 409: el producto tiene movimientos y la API no lo borra.
      if (mounted) showAppSnackBar(context, ex.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Producto>(
      future: _futuro,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Detalle del producto'),
              scrolledUnderElevation: 0,
              toolbarHeight: 64,
            ),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        final error = snap.error;
        if (error != null) {
          final noExiste = error is AppException && error.statusCode == 404;
          return Scaffold(
            appBar: AppBar(
              title: const Text('Detalle del producto'),
              scrolledUnderElevation: 0,
              toolbarHeight: 64,
            ),
            body: noExiste
                ? const EstadoView(
                    icon: Icons.search_off,
                    title: 'Producto no encontrado',
                    message: 'Puede que haya sido eliminado.',
                  )
                : EstadoView.error(
                    message: error is AppException
                        ? error.message
                        : 'Ocurrió un error inesperado.',
                    onAction: () => setState(_cargar),
                  ),
          );
        }
        return _contenido(context, snap.data!);
      },
    );
  }

  Widget _contenido(BuildContext context, Producto producto) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final delProducto = context.watch<MovimientosProvider>().delProducto(
      producto.id,
    );
    final esAdmin = context.select<AuthProvider, bool>((a) => a.esAdmin);

    Widget dato(String etiqueta, String valor) => Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            etiqueta,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              valor,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle'),
        scrolledUnderElevation: 0,
        toolbarHeight: 64,
        actions: [
          if (esAdmin) ...[
            IconButton(
              tooltip: 'Editar',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _editar(producto),
            ),
            IconButton(
              tooltip: 'Eliminar',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _eliminar(producto),
            ),
          ],
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(Spacing.lg),
        children: [
          Card.filled(
            margin: EdgeInsets.zero,
            color: cs.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.all(Spacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Spacing.sm,
                children: [
                  Text(
                    producto.nombre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge,
                  ),
                  Text(
                    producto.codigo,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: StatusBadge.stock(producto.estadoStock),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Spacing.md),
          dato('Categoría', producto.categoria.nombre),
          dato('Precio', formatMoneda(producto.precio)),
          dato('Stock actual', '${producto.stock} uds'),
          dato('Stock mínimo', '${producto.stockMinimo} uds'),
          dato('Descripción', producto.descripcion ?? '—'),
          const SizedBox(height: Spacing.lg),
          AppButton(
            label: 'Registrar movimiento',
            icon: Icons.swap_vert,
            onPressed: () => showAppSnackBar(context, 'Movimiento registrado'),
          ),
          const SizedBox(height: Spacing.xl),
          Text('Movimientos', style: theme.textTheme.titleLarge),
          const SizedBox(height: Spacing.md),
          if (context.watch<MovimientosProvider>().estadoCarga ==
              EstadoCarga.cargando)
            const Center(child: CircularProgressIndicator())
          else if (context.watch<MovimientosProvider>().estadoCarga ==
              EstadoCarga.error)
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.watch<MovimientosProvider>().error ??
                        'No pudimos cargar los movimientos.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: cs.error,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: context.read<MovimientosProvider>().cargar,
                  child: const Text('Reintentar'),
                ),
              ],
            )
          else if (delProducto.isEmpty)
            Text(
              'Este producto aún no tiene movimientos.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
              ),
            )
          else
            Column(
              spacing: Spacing.md,
              children: [
                for (final m in delProducto) MovimientoCard(movimiento: m),
              ],
            ),
        ],
      ),
    );
  }
}

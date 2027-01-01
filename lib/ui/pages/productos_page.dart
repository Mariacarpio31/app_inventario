import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/spacing.dart';
import '../../data/models/enums.dart';
import '../../state/auth_provider.dart';
import '../../state/carga_notifier.dart';
import '../../state/categorias_provider.dart';
import '../../state/productos_provider.dart';
import '../molecules/filter_chips_row.dart';
import '../molecules/search_field.dart';
import '../organisms/carga_view.dart';
import '../organisms/estado_view.dart';
import '../organisms/producto_card.dart';
import '../templates/lista_template.dart';

/// Lista paginada: la búsqueda y el filtro por categoría los hace la API;
/// al llegar al final del scroll se pide la página siguiente.
class ProductosPage extends StatefulWidget {
  const ProductosPage({super.key});

  @override
  State<ProductosPage> createState() => _ProductosPageState();
}

class _ProductosPageState extends State<ProductosPage> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_alDesplazar);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// A 200 px del final de la lista, se pide la página siguiente.
  void _alDesplazar() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200) {
      context.read<ProductosProvider>().cargarMas();
    }
  }

  Future<void> _abrirFiltroCategorias(BuildContext context) async {
    final productos = context.read<ProductosProvider>();
    final seleccion = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (_) =>
          _FiltroCategoriasSheet(seleccionada: productos.filtroCategoriaId),
    );
    if (seleccion == null) return;
    productos.filtrarPorCategoria(seleccion == 0 ? null : seleccion);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final productos = context.watch<ProductosProvider>();
    final esAdmin = context.select<AuthProvider, bool>((a) => a.esAdmin);
    final lista = productos.filtrados;
    final filtrando =
        productos.query.trim().isNotEmpty ||
        productos.filtroEstado != null ||
        productos.filtroCategoriaId != null;

    // Si la primera página no llena la pantalla no hay scroll que dispare la
    // siguiente: se pide aquí.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          _scroll.hasClients &&
          _scroll.position.maxScrollExtent == 0 &&
          productos.hayMas) {
        productos.cargarMas();
      }
    });

    return ListaTemplate(
      title: 'Productos',
      actions: [
        IconButton(
          tooltip: 'Filtrar por categoría',
          onPressed: () => _abrirFiltroCategorias(context),
          icon: Badge(
            isLabelVisible: productos.filtroCategoriaId != null,
            child: const Icon(Icons.filter_list),
          ),
        ),
      ],
      top: Column(
        spacing: Spacing.md,
        children: [
          // `buscar` espera a que dejes de escribir antes de consultar.
          SearchField(
            hint: 'Buscar por nombre o código',
            onChanged: productos.buscar,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: FilterChipsRow<EstadoStock?>(
              options: const {
                null: 'Todos',
                EstadoStock.disponible: 'Disponibles',
                EstadoStock.bajo: 'Stock bajo',
                EstadoStock.agotado: 'Agotados',
              },
              selected: productos.filtroEstado,
              onSelected: productos.filtrarPorEstado,
            ),
          ),
        ],
      ),
      // Solo ADMIN crea (a un bodeguero la API le respondería 403).
      fab: !esAdmin
          ? null
          : FloatingActionButton.extended(
              heroTag: 'fab-productos',
              onPressed: () => context.push('/productos/nuevo'),
              tooltip: 'Agregar',
              backgroundColor: cs.primaryContainer,
              foregroundColor: cs.onPrimaryContainer,
              icon: const Icon(Icons.add),
              label: const Text('Agregar'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.lg),
              ),
            ),
      body: CargaView(
        estado: productos.estadoCarga,
        error: productos.error,
        onReintentar: productos.cargar,
        datos: () => lista.isEmpty
            ? (filtrando
                  ? const EstadoView.vacio(
                      title: 'Sin resultados',
                      message:
                          'Ningún producto coincide con la búsqueda o los '
                          'filtros.',
                    )
                  : EstadoView.vacio(
                      title: 'Aún no hay productos',
                      message: esAdmin
                          ? 'Cuando registres el primero, aparecerá aquí.'
                          : 'Aún no se ha registrado ningún producto.',
                      actionLabel: esAdmin ? 'Crear producto' : null,
                      actionIcon: Icons.add,
                      onAction: esAdmin
                          ? () => context.push('/productos/nuevo')
                          : null,
                    ))
            : RefreshIndicator(
                onRefresh: () => productos.cargar(silencioso: true),
                child: ListView.separated(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    Spacing.lg,
                    0,
                    Spacing.lg,
                    88,
                  ),
                  itemCount: lista.length + (_hayPie(productos) ? 1 : 0),
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: Spacing.md),
                  itemBuilder: (context, i) {
                    if (i == lista.length) return _PieDeLista(productos);
                    return ProductoCard(
                      producto: lista[i],
                      onTap: () => context.push('/productos/${lista[i].id}'),
                    );
                  },
                ),
              ),
      ),
    );
  }

  bool _hayPie(ProductosProvider p) => p.cargandoMas || p.errorMas != null;
}

/// Lo que se ve al final de la lista: un indicador mientras llega la página
/// siguiente o, si falló, el mensaje con "Reintentar" (la lista se conserva).
class _PieDeLista extends StatelessWidget {
  const _PieDeLista(this.productos);

  final ProductosProvider productos;

  @override
  Widget build(BuildContext context) {
    if (productos.cargandoMas) {
      return const Padding(
        padding: EdgeInsets.all(Spacing.lg),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Column(
      children: [
        Text(
          productos.errorMas ?? '',
          textAlign: TextAlign.center,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        TextButton(
          onPressed: productos.cargarMas,
          child: const Text('Reintentar'),
        ),
      ],
    );
  }
}

/// Hoja inferior "Filtrar por categoría". Usa CategoriasProvider para no
/// depender de los datos falsos directamente desde la página.
class _FiltroCategoriasSheet extends StatelessWidget {
  const _FiltroCategoriasSheet({this.seleccionada});

  final int? seleccionada;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categorias = context.watch<CategoriasProvider>();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Spacing.lg,
          0,
          Spacing.lg,
          Spacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Filtrar por categoría', style: theme.textTheme.titleLarge),
            const SizedBox(height: Spacing.md),
            switch (categorias.estadoCarga) {
              EstadoCarga.cargando => const Center(
                child: Padding(
                  padding: EdgeInsets.all(Spacing.lg),
                  child: CircularProgressIndicator(),
                ),
              ),
              EstadoCarga.error => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Spacing.sm,
                children: [
                  Text(
                    categorias.error ?? 'No pudimos cargar las categorías.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                  TextButton(
                    onPressed: categorias.cargar,
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
              EstadoCarga.datos => Wrap(
                spacing: Spacing.sm,
                runSpacing: Spacing.sm,
                children: [
                  FilterChip(
                    label: const Text('Todas'),
                    selected: seleccionada == null,
                    onSelected: (_) => Navigator.pop(context, 0),
                  ),
                  for (final categoria in categorias.items)
                    FilterChip(
                      label: Text(categoria.nombre),
                      selected: seleccionada == categoria.id,
                      onSelected: (_) => Navigator.pop(context, categoria.id),
                    ),
                ],
              ),
            },
          ],
        ),
      ),
    );
  }
}

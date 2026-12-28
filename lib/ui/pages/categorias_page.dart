import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/spacing.dart';
import '../../data/models/categoria.dart';
import '../../state/auth_provider.dart';
import '../../state/categorias_provider.dart';
import '../molecules/app_snack_bar.dart';
import '../organisms/carga_view.dart';
import '../organisms/confirm_dialog.dart';
import '../organisms/estado_view.dart';
import '../templates/lista_template.dart';

class CategoriasPage extends StatelessWidget {
  const CategoriasPage({super.key});

  Future<void> _eliminar(BuildContext context, Categoria c) async {
    final confirmado = await showConfirmDialog(
      context,
      title: '¿Eliminar categoría?',
      message: 'Se eliminará «${c.nombre}». Esta acción no se puede deshacer.',
      confirmLabel: 'Eliminar',
      destructive: true,
    );
    if (!confirmado || !context.mounted) return;
    try {
      await context.read<CategoriasProvider>().eliminar(c.id);
      if (context.mounted) showAppSnackBar(context, 'Categoría eliminada');
    } on AppException catch (e) {
      // Por ejemplo un 409: la categoría tiene productos y la API no la borra.
      if (context.mounted) showAppSnackBar(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final categorias = context.watch<CategoriasProvider>();
    final esAdmin = context.select<AuthProvider, bool>((a) => a.esAdmin);

    return ListaTemplate(
      title: 'Categorías',
      // Solo ADMIN crea (a un bodeguero la API le respondería 403).
      fab: !esAdmin
          ? null
          : FloatingActionButton.extended(
              heroTag: 'fab-categorias',
              onPressed: () => context.push('/categorias/nueva'),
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
        estado: categorias.estadoCarga,
        error: categorias.error,
        onReintentar: categorias.cargar,
        datos: () => categorias.items.isEmpty
            ? const EstadoView.vacio(
                title: 'Sin categorías',
                message: 'Crea la primera con el botón «Agregar».',
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  Spacing.lg,
                  0,
                  Spacing.lg,
                  88,
                ),
                itemCount: categorias.items.length,
                separatorBuilder: (_, _) => const SizedBox(height: Spacing.md),
                itemBuilder: (context, i) {
                  final c = categorias.items[i];
                  return Card.filled(
                    margin: EdgeInsets.zero,
                    color: cs.surfaceContainerLow,
                    child: Padding(
                      padding: const EdgeInsets.all(Spacing.md),
                      child: Row(
                        spacing: Spacing.md,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: cs.secondaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.category,
                              size: 24,
                              color: cs.onSecondaryContainer,
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 2,
                              children: [
                                Text(
                                  c.nombre,
                                  style: theme.textTheme.titleMedium,
                                ),
                                Text(
                                  c.descripcion ?? '',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (esAdmin) ...[
                            IconButton(
                              tooltip: 'Editar',
                              icon: const Icon(Icons.edit_outlined),
                              color: cs.onSurfaceVariant,
                              onPressed: () =>
                                  context.push('/categorias/${c.id}/editar'),
                            ),
                            IconButton(
                              tooltip: 'Eliminar',
                              icon: const Icon(Icons.delete_outline),
                              color: cs.error,
                              onPressed: () => _eliminar(context, c),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/spacing.dart';
import '../../state/carga_notifier.dart';
import '../../state/categorias_provider.dart';
import '../../state/productos_provider.dart';
import '../atoms/app_button.dart';
import '../atoms/app_text_field.dart';
import '../molecules/app_snack_bar.dart';
import '../organisms/estado_view.dart';

/// Crear (id == null) o editar un producto. Guarda de verdad, con la API (o
/// los datos falsos). Al editar, el producto se pide por su id.
class ProductoFormPage extends StatefulWidget {
  const ProductoFormPage({super.key, this.id});

  final int? id;

  @override
  State<ProductoFormPage> createState() => _ProductoFormPageState();
}

class _ProductoFormPageState extends State<ProductoFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _codigo = TextEditingController();
  final _nombre = TextEditingController();
  final _descripcion = TextEditingController();
  final _precio = TextEditingController();
  final _stockMinimo = TextEditingController();
  int? _categoriaId;
  bool _cargando = false; // pidiendo el producto a editar
  String? _errorCarga;
  bool _noExiste = false;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    if (widget.id != null) _cargarProducto();
  }

  @override
  void dispose() {
    _codigo.dispose();
    _nombre.dispose();
    _descripcion.dispose();
    _precio.dispose();
    _stockMinimo.dispose();
    super.dispose();
  }

  Future<void> _cargarProducto() async {
    setState(() {
      _cargando = true;
      _errorCarga = null;
    });
    try {
      final p = await context.read<ProductosProvider>().obtenerPorId(
        widget.id!,
      );
      if (!mounted) return;
      setState(() {
        _codigo.text = p.codigo;
        _nombre.text = p.nombre;
        _descripcion.text = p.descripcion ?? '';
        _precio.text = p.precio.toStringAsFixed(2);
        _stockMinimo.text = p.stockMinimo.toString();
        _categoriaId = p.categoria.id;
        _cargando = false;
      });
    } on AppException catch (ex) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _noExiste = ex.statusCode == 404;
        _errorCarga = ex.message;
      });
    }
  }

  // Mismas reglas que la API (CreateProductoDto).
  String? Function(String?) _requerido(int max) => (v) {
    if (v == null || v.trim().isEmpty) return 'Este campo es obligatorio';
    if (v.trim().length > max) return 'Máximo $max caracteres';
    return null;
  };

  String? Function(String?) _opcional(int max) =>
      (v) => (v != null && v.trim().length > max)
      ? 'Máximo $max caracteres'
      : null;

  String? _precioValido(String? v) {
    if (v == null || v.trim().isEmpty) return 'Este campo es obligatorio';
    final n = double.tryParse(v.replaceAll(',', '.'));
    if (n == null || n < 0) return 'Ingresa un precio válido';
    return null;
  }

  String? _stockMinimoValido(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final n = int.tryParse(v.trim());
    if (n == null || n < 0) return 'Ingresa un número entero válido';
    return null;
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);
    final productos = context.read<ProductosProvider>();
    try {
      final codigo = _codigo.text;
      final nombre = _nombre.text;
      final descripcion = _descripcion.text;
      final precio = double.parse(_precio.text.replaceAll(',', '.'));
      final stockMinimo = _stockMinimo.text.trim().isEmpty
          ? null
          : int.parse(_stockMinimo.text.trim());
      final categoriaId = _categoriaId!;
      if (widget.id == null) {
        await productos.crear(
          codigo: codigo,
          nombre: nombre,
          descripcion: descripcion,
          precio: precio,
          stockMinimo: stockMinimo,
          categoriaId: categoriaId,
        );
      } else {
        await productos.actualizar(
          widget.id!,
          codigo: codigo,
          nombre: nombre,
          descripcion: descripcion,
          precio: precio,
          stockMinimo: stockMinimo,
          categoriaId: categoriaId,
        );
      }
      if (!mounted) return;
      showAppSnackBar(context, 'Producto guardado');
      context.pop();
    } on AppException catch (e) {
      if (!mounted) return;
      // Por ejemplo un 409: ya existe un producto con ese código. La persona
      // sigue en el formulario, con lo que escribió, y puede corregirlo.
      setState(() => _guardando = false);
      showAppSnackBar(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editando = widget.id != null;
    final titulo = editando ? 'Editar producto' : 'Nuevo producto';
    if (_cargando) {
      return Scaffold(
        appBar: AppBar(
          title: Text(titulo),
          scrolledUnderElevation: 0,
          toolbarHeight: 64,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_noExiste) {
      return Scaffold(
        appBar: AppBar(
          title: Text(titulo),
          scrolledUnderElevation: 0,
          toolbarHeight: 64,
        ),
        body: const EstadoView(
          icon: Icons.search_off,
          title: 'Producto no encontrado',
          message: 'Puede que haya sido eliminado.',
        ),
      );
    }
    if (_errorCarga != null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(titulo),
          scrolledUnderElevation: 0,
          toolbarHeight: 64,
        ),
        body: EstadoView.error(
          message: _errorCarga!,
          onAction: _cargarProducto,
        ),
      );
    }

    final categoriasState = context.watch<CategoriasProvider>();
    final categorias = categoriasState.items;
    return Scaffold(
      appBar: AppBar(
        title: Text(titulo),
        scrolledUnderElevation: 0,
        toolbarHeight: 64,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(Spacing.lg),
          children: [
            Column(
              spacing: Spacing.md,
              children: [
                AppTextField(
                  label: 'Código',
                  controller: _codigo,
                  validator: _requerido(30),
                  textInputAction: TextInputAction.next,
                ),
                AppTextField(
                  label: 'Nombre',
                  controller: _nombre,
                  validator: _requerido(120),
                  textInputAction: TextInputAction.next,
                ),
                AppTextField(
                  label: 'Descripción',
                  controller: _descripcion,
                  validator: _opcional(255),
                  textInputAction: TextInputAction.next,
                ),
                AppTextField(
                  label: 'Precio',
                  controller: _precio,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  validator: _precioValido,
                ),
                AppTextField(
                  label: 'Stock mínimo',
                  controller: _stockMinimo,
                  helper: 'El stock actual cambia solo con movimientos.',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  validator: _stockMinimoValido,
                ),
                if (categoriasState.estadoCarga == EstadoCarga.cargando)
                  const LinearProgressIndicator()
                else if (categoriasState.estadoCarga == EstadoCarga.error)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          categoriasState.error ??
                              'No pudimos cargar las categorías.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.error,
                              ),
                        ),
                      ),
                      TextButton(
                        onPressed: categoriasState.cargar,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                DropdownButtonFormField<int>(
                  initialValue:
                      categorias.isEmpty ||
                          categorias.any((c) => c.id == _categoriaId)
                      ? _categoriaId
                      : null,
                  decoration: const InputDecoration(labelText: 'Categoría'),
                  items: [
                    for (final c in categorias)
                      DropdownMenuItem(value: c.id, child: Text(c.nombre)),
                  ],
                  validator: (v) =>
                      v == null ? 'Selecciona una categoría' : null,
                  onChanged: (v) => setState(() => _categoriaId = v),
                ),
                const SizedBox(height: Spacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: Spacing.sm,
                  children: [
                    AppButton(
                      label: 'Cancelar',
                      style: AppButtonStyle.outlined,
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go('/productos'),
                    ),
                    AppButton(
                      label: _guardando ? 'Guardando…' : 'Guardar',
                      onPressed: _guardando ? null : _guardar,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

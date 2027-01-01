import 'categoria.dart';
import 'enums.dart';

class Producto {
  const Producto({
    required this.id,
    required this.codigo,
    required this.nombre,
    required this.stock,
    required this.stockMinimo,
    required this.precio,
    required this.categoria,
    this.descripcion,
  });

  final int id;
  final String codigo;
  final String nombre;
  final int stock;
  final int stockMinimo;
  final double precio;
  final Categoria categoria;
  final String? descripcion;

  /// Igual que la regla de negocio de la API:
  /// Agotado cuando `stock == 0`, Stock bajo cuando `0 < stock <= stockMinimo`,
  /// Disponible cuando `stock > stockMinimo`.
  EstadoStock get estadoStock {
    if (stock <= 0) return EstadoStock.agotado;
    if (stock <= stockMinimo) return EstadoStock.bajo;
    return EstadoStock.disponible;
  }

  /// Lee el JSON de la API. El `precio` llega como texto (Decimal de Prisma,
  /// por ejemplo "48.90"), así que se convierte con `double.parse`.
  factory Producto.fromJson(Map<String, dynamic> json) {
    final precioCrudo = json['precio'];
    final categoriaCruda = json['categoria'];
    return Producto(
      id: json['id'] as int,
      codigo: json['codigo'] as String,
      nombre: json['nombre'] as String,
      descripcion: json['descripcion'] as String?,
      precio: precioCrudo is num
          ? precioCrudo.toDouble()
          : double.parse('$precioCrudo'),
      stock: (json['stock'] as num).toInt(),
      stockMinimo: (json['stockMinimo'] as num).toInt(),
      categoria: categoriaCruda is Map<String, dynamic>
          ? Categoria.fromJson(categoriaCruda)
          : Categoria(id: (json['categoriaId'] as num).toInt(), nombre: ''),
    );
  }
}

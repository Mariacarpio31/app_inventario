// Datos falsos para el prototipo. En la clase 4 los entregan los
// repositorios falsos a través de los providers; en la clase 5 los
// reemplaza la API real vía Dio (y en la 6 la lista es paginada).
import '../models/categoria.dart';
import '../models/enums.dart';
import '../models/movimiento.dart';
import '../models/producto.dart';

const _herramientas = Categoria(
  id: 1,
  nombre: 'Herramientas',
  descripcion: 'Manuales y eléctricas',
);
const _electricos = Categoria(
  id: 2,
  nombre: 'Eléctricos',
  descripcion: 'Cables, tomas e interruptores',
);
const _seguridad = Categoria(
  id: 3,
  nombre: 'Seguridad',
  descripcion: 'Equipo de protección personal',
);
const _plomeria = Categoria(
  id: 4,
  nombre: 'Plomería',
  descripcion: 'Tuberías y accesorios',
);

const categoriasMock = [_herramientas, _electricos, _seguridad, _plomeria];

// 12 productos para que el límite de 10 por página muestre una segunda página.
const productosMock = [
  Producto(
    id: 1,
    codigo: 'HER-0012',
    nombre: 'Taladro percutor 650W',
    stock: 24,
    stockMinimo: 5,
    precio: 48.90,
    categoria: _herramientas,
    descripcion: 'Taladro percutor de 650W con velocidad variable.',
  ),
  Producto(
    id: 2,
    codigo: 'ELE-0031',
    nombre: 'Cable eléctrico 12 AWG (rollo)',
    stock: 4,
    stockMinimo: 10,
    precio: 62.00,
    categoria: _electricos,
    descripcion: 'Rollo de 100 metros.',
  ),
  Producto(
    id: 3,
    codigo: 'EPP-0007',
    nombre: 'Casco de seguridad',
    stock: 0,
    stockMinimo: 5,
    precio: 12.50,
    categoria: _seguridad,
    descripcion: 'Casco de seguridad certificado.',
  ),
  Producto(
    id: 4,
    codigo: 'EPP-0015',
    nombre: 'Guantes de nitrilo (caja)',
    stock: 56,
    stockMinimo: 20,
    precio: 9.75,
    categoria: _seguridad,
    descripcion: 'Caja con 100 guantes de nitrilo.',
  ),
  Producto(
    id: 5,
    codigo: 'HER-0020',
    nombre: 'Martillo de carpintero',
    stock: 12,
    stockMinimo: 4,
    precio: 18.25,
    categoria: _herramientas,
    descripcion: 'Martillo con mango de fibra de vidrio.',
  ),
  Producto(
    id: 6,
    codigo: 'ELE-0042',
    nombre: 'Interruptor doble',
    stock: 30,
    stockMinimo: 10,
    precio: 4.80,
    categoria: _electricos,
    descripcion: 'Interruptor doble para instalación empotrada.',
  ),
  Producto(
    id: 7,
    codigo: 'PLM-0003',
    nombre: 'Tubería PVC 1/2"',
    stock: 2,
    stockMinimo: 10,
    precio: 3.20,
    categoria: _plomeria,
    descripcion: 'Tubería PVC de 1/2 pulgada, 3 metros.',
  ),
  Producto(
    id: 8,
    codigo: 'ELE-0050',
    nombre: 'Cinta aislante',
    stock: 18,
    stockMinimo: 6,
    precio: 2.60,
    categoria: _electricos,
    descripcion: 'Cinta aislante de PVC, 20 metros.',
  ),
  Producto(
    id: 9,
    codigo: 'HER-0033',
    nombre: 'Destornillador de cruz',
    stock: 15,
    stockMinimo: 5,
    precio: 5.40,
    categoria: _herramientas,
    descripcion: 'Mango aislado, punta magnética.',
  ),
  Producto(
    id: 10,
    codigo: 'PLM-0011',
    nombre: 'Codo PVC 1/2"',
    stock: 40,
    stockMinimo: 12,
    precio: 1.15,
    categoria: _plomeria,
    descripcion: 'Codo de 90 grados para tubería PVC.',
  ),
  Producto(
    id: 11,
    codigo: 'EPP-0022',
    nombre: 'Gafas de protección',
    stock: 3,
    stockMinimo: 8,
    precio: 7.90,
    categoria: _seguridad,
    descripcion: 'Gafas con lente antiempañante.',
  ),
  Producto(
    id: 12,
    codigo: 'ELE-0061',
    nombre: 'Toma eléctrica doble',
    stock: 22,
    stockMinimo: 8,
    precio: 6.30,
    categoria: _electricos,
    descripcion: 'Toma doble con conexión a tierra, blanca.',
  ),
];

final movimientosMock = [
  Movimiento(
    id: 1,
    producto: productosMock[0],
    tipo: TipoMovimiento.entrada,
    cantidad: 20,
    fecha: DateTime(2026, 11, 6, 9, 30),
    observaciones: 'Compra a proveedor',
  ),
  Movimiento(
    id: 2,
    producto: productosMock[1],
    tipo: TipoMovimiento.salida,
    cantidad: 5,
    fecha: DateTime(2026, 11, 5, 15, 10),
    observaciones: 'Entrega a obra',
  ),
  Movimiento(
    id: 3,
    producto: productosMock[3],
    tipo: TipoMovimiento.entrada,
    cantidad: 10,
    fecha: DateTime(2026, 11, 3, 11, 0),
    observaciones: 'Reposición de stock',
  ),
  Movimiento(
    id: 4,
    producto: productosMock[5],
    tipo: TipoMovimiento.salida,
    cantidad: 2,
    fecha: DateTime(2026, 11, 3, 8, 45),
    observaciones: 'Uso en bodega',
  ),
  Movimiento(
    id: 5,
    producto: productosMock[2],
    tipo: TipoMovimiento.salida,
    cantidad: 1,
    fecha: DateTime(2026, 11, 2, 16, 20),
    observaciones: 'Entrega a técnico',
  ),
];

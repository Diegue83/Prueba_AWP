import '../../data/models/producto.dart';

/// Datos capturados que pasan de la pantalla de referencia a la confirmación del pago.
class FlujoPago {
  FlujoPago({required this.producto, required this.monto, this.referencia})
    : assert(referencia != null || !producto.requiereReferencia);

  final Producto producto;
  final double monto;
  final String? referencia;

  double get comision => producto.comision;

  double get total => monto + comision;
}

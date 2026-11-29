import '../../core/format/formato.dart';
import '../../data/models/pago.dart';
import '../../data/models/producto.dart';

/// Ticket de compra. Se genera para cualquier resultado, también cuando el proveedor rechazó el pago,
/// e incluye los teléfonos de aclaraciones que el servicio publica en su leyenda.
class Ticket {
  const Ticket({required this.pago, this.producto});

  final Pago pago;
  final Producto? producto;

  static final RegExp _telefono = RegExp(r'(\*\d{3,4})|(\b(?:01[\s-]?)?(?:800|900|\d{2,3})[\s-]?\d{3,4}[\s-]?\d{4}\b)');

  static List<String> telefonosEn(String? texto) {
    if (texto == null || texto.isEmpty) {
      return const [];
    }
    final vistos = <String>{};
    return [
      for (final coincidencia in _telefono.allMatches(texto))
        if (vistos.add(coincidencia.group(0)!.replaceAll(RegExp(r'[\s-]'), ''))) coincidencia.group(0)!.trim(),
    ];
  }

  String get servicio => pago.servicio ?? producto?.servicio ?? 'Producto ${pago.idProducto}';

  String? get leyenda => producto?.leyenda;

  List<String> get telefonosAclaraciones => telefonosEn(leyenda);

  /// Motivo que se muestra cuando el pago no se aplicó.
  String? get motivoRechazo {
    if (pago.estatus.esExitoso) {
      return null;
    }
    final codigo = pago.codigoProveedor;
    return codigo == null ? pago.mensaje : '${pago.mensaje} (código del proveedor: $codigo)';
  }

  String? get nombreProducto => pago.producto ?? producto?.producto;

  String aTexto() {
    final lineas = <String>[
      'GestoPago - Ticket de pago',
      'Estado: ${pago.estatus.etiqueta}',
      'Servicio: $servicio${nombreProducto == null ? '' : ' - $nombreProducto'}',
      if (pago.referencia != null) 'Referencia: ${pago.referencia}',
      'Importe: ${Formato.moneda(pago.monto)}',
      'Comisión: ${Formato.moneda(pago.comision)}',
      'Total: ${Formato.moneda(pago.total)}',
      'Folio: ${pago.numAutorizacion ?? 'sin folio del proveedor'}',
      'Número de pago: ${pago.idPago}',
      'Fecha: ${Formato.fechaHora(pago.fecha)}',
      if (motivoRechazo != null) 'Motivo: $motivoRechazo',
      if (telefonosAclaraciones.isNotEmpty) 'Aclaraciones: ${telefonosAclaraciones.join(', ')}',
      if (telefonosAclaraciones.isEmpty && leyenda != null) 'Aclaraciones: $leyenda',
    ];
    return lineas.join('\n');
  }
}

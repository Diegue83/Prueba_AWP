import '../../core/api/api_exception.dart';
import '../models/producto.dart';
import '../models/referencia.dart';
import '../repositories/pago_repository.dart';

/// Decide cómo se valida una referencia. PuntoRed solo verifica servicios con producto de consulta;
/// para el resto, o si el proveedor no responde, se usa una validación simulada con reglas locales.
/// Un rechazo real del proveedor nunca se reemplaza por la simulada.
class ValidacionReferencia {
  const ValidacionReferencia(this._pagos);

  final PagoRepository _pagos;

  Future<ReferenciaVerificada> validar(Producto producto, String referencia) async {
    if (!producto.verificablePorProveedor) {
      return ValidacionSimulada.validar(producto, referencia);
    }
    try {
      final resultado = await _pagos.verificarReferencia(producto, referencia);
      return resultado.estado == EstadoReferencia.noVerificada
          ? ValidacionSimulada.validar(producto, referencia)
          : resultado;
    } on ApiException catch (e) {
      final fallaDelProveedor = e.sinRespuestaDelServidor || (e.estatusHttp ?? 0) >= 500;
      if (!fallaDelProveedor) {
        rethrow;
      }
      return ValidacionSimulada.validar(producto, referencia);
    }
  }
}

class ValidacionSimulada {
  const ValidacionSimulada._();

  static final RegExp _telefono = RegExp(r'^[2-9]\d{9}$');
  static final RegExp _codigoDeBarras = RegExp(r'^\d{12,40}$');
  static final RegExp _referencia = RegExp(r'^[A-Z0-9-]{4,40}$');
  static final RegExp _digito = RegExp(r'\d');

  static const _avisoValida =
      'Validación simulada: el proveedor confirmará la referencia al procesar el pago.';

  static ReferenciaVerificada validar(Producto producto, String referencia) {
    final dato = referencia.trim().toUpperCase();
    final motivo = _motivoDeRechazo(producto, dato);
    return ReferenciaVerificada(
      estado: motivo == null ? EstadoReferencia.valida : EstadoReferencia.invalida,
      referencia: dato,
      mensaje: motivo ?? _avisoValida,
      idServicio: producto.idServicio,
      idProducto: producto.idProducto,
      simulada: true,
    );
  }

  static String? _motivoDeRechazo(Producto producto, String dato) {
    if (producto.pideTelefono) {
      if (!_telefono.hasMatch(dato)) {
        return 'El número debe tener 10 dígitos y no puede empezar con 0 o 1';
      }
    } else if (producto.tipoReferencia == 'c') {
      if (!_codigoDeBarras.hasMatch(dato)) {
        return 'El código de barras debe tener entre 12 y 40 dígitos';
      }
    } else if (!_referencia.hasMatch(dato) || !_digito.hasMatch(dato)) {
      return 'La referencia debe tener entre 4 y 40 caracteres e incluir al menos un número';
    }
    final caracteres = dato.replaceAll('-', '');
    if (caracteres.split('').toSet().length == 1) {
      return 'La referencia no puede repetir un solo carácter';
    }
    if ('01234567890123456789'.contains(caracteres) || '98765432109876543210'.contains(caracteres)) {
      return 'La referencia no puede ser una secuencia consecutiva';
    }
    return null;
  }
}

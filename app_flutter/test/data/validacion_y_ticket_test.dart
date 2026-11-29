import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_app/core/api/api_exception.dart';
import 'package:gestopago_app/core/security/totp.dart';
import 'package:gestopago_app/data/models/pago.dart';
import 'package:gestopago_app/data/models/producto.dart';
import 'package:gestopago_app/data/models/referencia.dart';
import 'package:gestopago_app/data/repositories/pago_repository.dart';
import 'package:gestopago_app/data/validacion/validacion_referencia.dart';
import 'package:gestopago_app/shared/ticket/ticket.dart';
import 'package:mocktail/mocktail.dart';

import 'modelos_test.dart';

class PagoRepositoryFalso extends Mock implements PagoRepository {}

void main() {
  setUpAll(() => registerFallbackValue(Producto.desdeJson(productoJson())));

  test('TOTP coincide con el vector de prueba del RFC 6238 (SHA-1)', () {
    const secreto = 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ';
    expect(Totp.generar(secreto, DateTime.fromMillisecondsSinceEpoch(59 * 1000, isUtc: true), digitos: 8), '94287082');
    expect(
      Totp.generar(secreto, DateTime.fromMillisecondsSinceEpoch(1111111109 * 1000, isUtc: true), digitos: 8),
      '07081804',
    );
    expect(Totp.generar(secreto, DateTime.fromMillisecondsSinceEpoch(59 * 1000, isUtc: true)), '287082');
  });

  test('Servicio.agrupar marca solo los servicios con producto de consulta como verificables', () {
    final servicios = Servicio.agrupar([
      productoJson(idProducto: 1, idServicio: 10),
      productoJson(idProducto: 2, idServicio: 20, tipoFront: 2, tipoReferencia: 'b'),
      productoJson(idProducto: 3, idServicio: 20, tipoFront: 4, tipoReferencia: 'b'),
    ].map(Producto.desdeJson));

    final porId = {for (final s in servicios) s.idServicio: s.productos.single};
    expect(porId[10]!.verificablePorProveedor, isFalse);
    expect(porId[20]!.verificablePorProveedor, isTrue);
  });

  group('validación simulada', () {
    final telefono = Producto.desdeJson(productoJson());
    final recibo = Producto.desdeJson(productoJson(tipoFront: 2, tipoReferencia: 'b'));
    final barras = Producto.desdeJson(productoJson(tipoFront: 2, tipoReferencia: 'c'));

    test('acepta datos con formato válido y lo indica como simulado', () {
      final resultado = ValidacionSimulada.validar(telefono, '5512345678');
      expect(resultado.esValida, isTrue);
      expect(resultado.simulada, isTrue);
      expect(ValidacionSimulada.validar(recibo, 'abc-12345').esValida, isTrue);
      expect(ValidacionSimulada.validar(barras, '554079041238583973').esValida, isTrue);
    });

    test('rechaza datos imposibles', () {
      expect(ValidacionSimulada.validar(telefono, '0512345678').esValida, isFalse);
      expect(ValidacionSimulada.validar(telefono, '5555555555').esValida, isFalse);
      expect(ValidacionSimulada.validar(recibo, 'ABCDEF').esValida, isFalse);
      expect(ValidacionSimulada.validar(recibo, '123456789').esValida, isFalse);
      expect(ValidacionSimulada.validar(barras, 'ABC123456789').esValida, isFalse);
    });
  });

  group('ValidacionReferencia', () {
    late PagoRepositoryFalso repositorio;
    final verificable = Producto.desdeJson(productoJson(tipoFront: 2, tipoReferencia: 'b')).conVerificacion(true);
    final noVerificable = Producto.desdeJson(productoJson(tipoFront: 2, tipoReferencia: 'b'));

    setUp(() => repositorio = PagoRepositoryFalso());

    test('sin producto de consulta no llama al proveedor y usa la simulada', () async {
      final resultado = await ValidacionReferencia(repositorio).validar(noVerificable, 'ABC-1234');

      expect(resultado.simulada, isTrue);
      verifyNever(() => repositorio.verificarReferencia(any(), any()));
    });

    test('un rechazo real del proveedor se respeta', () async {
      when(() => repositorio.verificarReferencia(any(), any())).thenAnswer((_) async => const ReferenciaVerificada(
            estado: EstadoReferencia.invalida,
            referencia: 'ABC-1234',
            mensaje: 'Referencia Invalida',
            idServicio: 10,
            idProducto: 1,
          ));

      final resultado = await ValidacionReferencia(repositorio).validar(verificable, 'ABC-1234');

      expect(resultado.esValida, isFalse);
      expect(resultado.simulada, isFalse);
    });

    test('si el proveedor falla o no responde se usa la simulada', () async {
      when(() => repositorio.verificarReferencia(any(), any()))
          .thenThrow(const ApiException(mensaje: 'Error', estatusHttp: 502, clave: 'ERROR_COMUNICACION_GESTOPAGO'));

      final resultado = await ValidacionReferencia(repositorio).validar(verificable, 'ABC-1234');

      expect(resultado.esValida, isTrue);
      expect(resultado.simulada, isTrue);
    });

    test('un error de datos del backend no se oculta con la simulada', () async {
      when(() => repositorio.verificarReferencia(any(), any()))
          .thenThrow(const ApiException(mensaje: 'Datos inválidos', estatusHttp: 400, clave: 'ERROR_VALIDACION'));

      expect(() => ValidacionReferencia(repositorio).validar(verificable, 'ABC-1234'), throwsA(isA<ApiException>()));
    });
  });

  group('Ticket', () {
    const leyenda = 'Recibe soporte las 24h marcando al *787 o al 55 9014 9864, o al 800 890 9294. '
        'Conserva tu comprobante de pago.';
    final producto = productoConLeyenda(leyenda);

    test('extrae los teléfonos de aclaraciones de la leyenda del servicio', () {
      expect(Ticket.telefonosEn(leyenda), ['*787', '55 9014 9864', '800 890 9294']);
      expect(Ticket.telefonosEn('Conserva tu comprobante.'), isEmpty);
    });

    test('un pago rechazado genera ticket con motivo, código y aclaraciones', () {
      const pago = Pago(
        idPago: 31,
        estatus: EstatusPago.rechazado,
        idProducto: 1,
        servicio: 'ABIB',
        referencia: '5512345678',
        monto: 100,
        comision: 0,
        total: 100,
        codigoProveedor: '05',
        mensaje: 'El proveedor rechazó el pago; el monto se devolvió a tu cuenta',
      );
      final ticket = Ticket(pago: pago, producto: producto);

      expect(ticket.motivoRechazo, contains('código del proveedor: 05'));
      final texto = ticket.aTexto();
      expect(texto, contains('Estado: Rechazado'));
      expect(texto, contains('Número de pago: 31'));
      expect(texto, contains('Aclaraciones: *787, 55 9014 9864, 800 890 9294'));
    });

    test('un pago exitoso no muestra motivo de rechazo', () {
      const pago = Pago(idPago: 1, estatus: EstatusPago.aplicado, idProducto: 1, mensaje: 'ok', numAutorizacion: '9001');
      expect(Ticket(pago: pago).motivoRechazo, isNull);
      expect(Ticket(pago: pago).aTexto(), contains('Folio: 9001'));
    });
  });
}

Producto productoConLeyenda(String leyenda) => Producto(
      idProducto: 1,
      producto: 'ABIB 100',
      idServicio: 2284,
      servicio: 'ABIB',
      idCategoria: 13,
      precio: 100,
      tipoFront: TipoFront.recarga,
      tipoReferencia: 'a',
      leyenda: leyenda,
    );

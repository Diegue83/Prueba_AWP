import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_app/core/security/totp.dart';
import 'package:gestopago_app/data/models/pago.dart';
import 'package:gestopago_app/data/models/producto.dart';
import 'package:gestopago_app/shared/ticket/ticket.dart';

void main() {
  test('TOTP coincide con el vector de prueba del RFC 6238 (SHA-1)', () {
    const secreto = 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ';
    expect(
      Totp.generar(
        secreto,
        DateTime.fromMillisecondsSinceEpoch(59 * 1000, isUtc: true),
        digitos: 8,
      ),
      '94287082',
    );
    expect(
      Totp.generar(
        secreto,
        DateTime.fromMillisecondsSinceEpoch(1111111109 * 1000, isUtc: true),
        digitos: 8,
      ),
      '07081804',
    );
    expect(
      Totp.generar(
        secreto,
        DateTime.fromMillisecondsSinceEpoch(59 * 1000, isUtc: true),
      ),
      '287082',
    );
  });

  group('Ticket', () {
    const leyenda =
        'Recibe soporte las 24h marcando al *787 o al 55 9014 9864, o al 800 890 9294. '
        'Conserva tu comprobante de pago.';
    final producto = productoConLeyenda(leyenda);

    test('extrae los teléfonos de aclaraciones de la leyenda del servicio', () {
      expect(Ticket.telefonosEn(leyenda), [
        '*787',
        '55 9014 9864',
        '800 890 9294',
      ]);
      expect(Ticket.telefonosEn('Conserva tu comprobante.'), isEmpty);
    });

    test(
      'un pago rechazado genera ticket con motivo, código y aclaraciones',
      () {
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
          mensaje:
              'El proveedor rechazó el pago; el monto se devolvió a tu cuenta',
        );
        final ticket = Ticket(pago: pago, producto: producto);

        expect(ticket.motivoRechazo, contains('código del proveedor: 05'));
        final texto = ticket.aTexto();
        expect(texto, contains('Estado: Rechazado'));
        expect(texto, contains('Número de pago: 31'));
        expect(
          texto,
          contains('Aclaraciones: *787, 55 9014 9864, 800 890 9294'),
        );
      },
    );

    test('un pago exitoso no muestra motivo de rechazo', () {
      const pago = Pago(
        idPago: 1,
        estatus: EstatusPago.aplicado,
        idProducto: 1,
        mensaje: 'ok',
        numAutorizacion: '9001',
      );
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

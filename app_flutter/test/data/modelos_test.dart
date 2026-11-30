import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_app/data/models/clasificacion_catalogo.dart';
import 'package:gestopago_app/data/models/pago.dart';
import 'package:gestopago_app/data/models/producto.dart';
import 'package:gestopago_app/data/models/sesion.dart';
import 'package:gestopago_app/data/models/identificacion_mexicana.dart';
import 'package:gestopago_app/data/repositories/pago_repository.dart';

Map<String, dynamic> productoJson({
  int idProducto = 1,
  int idServicio = 10,
  String servicio = 'TELCEL',
  int tipoFront = 1,
  num precio = 50,
  int categoria = 2,
  String? tipoReferencia = 'a',
}) => {
  'idProducto': idProducto,
  'producto': 'Producto $idProducto',
  'idServicio': idServicio,
  'servicio': servicio,
  'idCatTipoServicio': categoria,
  'precio': precio,
  'tipoFront': tipoFront,
  'tipoReferencia': tipoReferencia,
};

void main() {
  group('Producto y Servicio', () {
    test(
      'agrupa por proveedor, ordena por precio y descarta lo que no se puede pagar',
      () {
        final productos = [
          productoJson(idProducto: 2, precio: 100),
          productoJson(idProducto: 1, precio: 20),
          productoJson(
            idProducto: 3,
            idServicio: 20,
            servicio: 'CFE',
            tipoFront: 2,
            precio: 8,
            categoria: 5,
          ),
          productoJson(
            idProducto: 4,
            idServicio: 20,
            servicio: 'CFE',
            tipoFront: 4,
            categoria: 5,
          ),
          productoJson(
            idProducto: 5,
            idServicio: 30,
            servicio: 'Cash in',
            tipoFront: 30,
          ),
        ].map(Producto.desdeJson);

        final servicios = Servicio.agrupar(productos);

        expect(servicios.map((s) => s.nombre), ['CFE', 'TELCEL']);
        expect(servicios[1].productos.map((p) => p.idProducto), [1, 2]);
        expect(servicios[0].productos.single.idProducto, 3);
      },
    );

    test('cada servicio es su propia tarjeta y las variantes comparten compañía', () {
      final servicios = Servicio.agrupar(
        [
          productoJson(idProducto: 1, idServicio: 115, servicio: 'AT-T', categoria: 3),
          productoJson(idProducto: 2, idServicio: 108, servicio: 'AT-T Pospago', tipoFront: 2, categoria: 3),
          productoJson(idProducto: 3, idServicio: 124, servicio: 'Movistar', categoria: 1),
          productoJson(idProducto: 4, idServicio: 87, servicio: 'Movistar Pospago', tipoFront: 2, categoria: 1),
        ].map(Producto.desdeJson),
      );

      expect(servicios.map((s) => s.nombre), ['AT-T', 'AT-T Pospago', 'Movistar', 'Movistar Pospago']);
      expect(servicios.map((s) => s.compania), ['AT&T', 'AT&T', 'Movistar', 'Movistar']);
      expect(servicios.every((s) => s.productos.length == 1), isTrue);
    });

    test('las variantes reales de Telcel son tarjetas separadas de la compañía Telcel', () {
      final productos = [
        productoJson(idProducto: 1, idServicio: 133, servicio: 'Telcel'),
        productoJson(idProducto: 2, idServicio: 3584, servicio: 'Telcel Datos'),
        productoJson(idProducto: 3, idServicio: 734, servicio: 'Telcel Pospago', tipoFront: 2),
        productoJson(idProducto: 4, idServicio: 160, servicio: 'Telcel Paquetes de Datos'),
        productoJson(idProducto: 5, idServicio: 159, servicio: 'Telcel Paquetes Amigo'),
        productoJson(idProducto: 6, idServicio: 3084, servicio: 'Telcel Amigo Entretenimiento'),
      ].map(Producto.desdeJson).toList();

      final servicios = Servicio.agrupar(productos);

      expect(servicios, hasLength(6));
      expect(servicios.map((s) => s.compania).toSet(), {'Telcel'});
      expect(servicios.map((s) => s.nombre), containsAll(['Telcel Datos', 'Telcel Pospago']));
      expect(servicios.map((s) => s.tipo).toSet(), {TipoServicio.telefoniaMovil});
    });

    test(
      'sugiere los segmentos iniciales de RFC y CURP sin inventar sus caracteres finales',
      () {
        final nacimiento = DateTime(1995, 3, 12);
        final rfc = IdentificacionMexicana.rfcPrefijo(
          nombre: 'Zayda',
          segundoNombre: null,
          apellidoPaterno: 'Vargas',
          apellidoMaterno: 'Vargas',
          fechaNacimiento: nacimiento,
        );
        final curp = IdentificacionMexicana.curpPrefijo(
          nombre: 'Zayda',
          segundoNombre: null,
          apellidoPaterno: 'Vargas',
          apellidoMaterno: 'Vargas',
          fechaNacimiento: nacimiento,
          sexo: 'MUJER',
          estado: 'Guanajuato',
        );

        expect(rfc, 'VAVZ950312');
        expect(curp, 'VAVZ950312MGTRRY0');
        expect(curp, hasLength(17));
        expect(
          IdentificacionMexicana.curpPrefijo(
            nombre: 'Zayda',
            segundoNombre: null,
            apellidoPaterno: 'Vargas',
            apellidoMaterno: 'Vargas',
            fechaNacimiento: nacimiento,
            sexo: 'MUJER',
            estado: 'Estado desconocido',
          ),
          isNull,
        );
      },
    );

    test('reglas de captura según tipoFront, tipoReferencia y categoría', () {
      final recargaTelefono = Producto.desdeJson(productoJson());
      final recargaConReferencia = Producto.desdeJson(
        productoJson(tipoReferencia: 'b'),
      );
      final pagoServicio = Producto.desdeJson(
        productoJson(tipoFront: 2, precio: 9.5, tipoReferencia: 'b'),
      );
      final canjeable = Producto.desdeJson(productoJson(categoria: 10));

      expect(recargaTelefono.pideTelefono, isTrue);
      expect(recargaTelefono.tieneMontoFijo, isTrue);
      expect(recargaTelefono.comision, 0);
      expect(recargaConReferencia.pideTelefono, isFalse);
      expect(pagoServicio.tieneMontoFijo, isFalse);
      expect(pagoServicio.comision, 9.5);
      expect(canjeable.requiereReferencia, isFalse);
    });
  });

  group('SolicitudPago', () {
    test(
      'en recargas con teléfono lo manda en "telefono" y en pagos de servicio en "referencia"',
      () {
        final recarga = SolicitudPago(
          numeroCuenta: '1000000001',
          producto: Producto.desdeJson(productoJson()),
          monto: 50,
          codigo2fa: '123456',
          referencia: '5512345678',
        ).aJson();
        final servicio = SolicitudPago(
          numeroCuenta: '1000000001',
          producto: Producto.desdeJson(
            productoJson(tipoFront: 2, tipoReferencia: 'b'),
          ),
          monto: 345.678,
          codigo2fa: '123456',
          referencia: 'ABC-123',
        ).aJson();

        expect(recarga['telefono'], '5512345678');
        expect(recarga.containsKey('referencia'), isFalse);
        expect(servicio['referencia'], 'ABC-123');
        expect(servicio.containsKey('telefono'), isFalse);
        expect(servicio['monto'], 345.68);
      },
    );
  });

  test('la compañía usa el nombre real del proveedor sin juntar entidades distintas', () {
    final companias = Companias.asignar({
      1: 'Netwey',
      2: 'Netwey Movil',
      3: 'Netwey Internet Prepagado',
      4: 'big Hogar',
      5: 'big Conecta',
      6: 'Cinemex Dulceria',
      7: 'Cinemex Platino',
      8: 'UPA by ¡Recorcholis!',
      9: '¡Recorcholis!',
      10: 'Free Fire (usuarios Telcel)',
      11: 'Caliente.Mx',
      12: 'Enlace (TotalPlay Empresarial)',
      13: 'Xbox Game Pass Ultimate',
      14: 'JMAS (Chihuahua)',
      15: 'JMAS (Juarez)',
      16: 'Gobierno de Jalisco',
      17: 'Gobierno de Sonora',
      18: 'Soriana Movil',
      19: 'On Internet',
      20: 'Razer Gold',
      21: 'Airalo',
      22: 'MVNO Airalo',
      23: 'Xbox',
    });

    expect([companias[1], companias[2], companias[3]], everyElement('Netwey'));
    expect(companias[4], 'big Hogar');
    expect(companias[5], 'big Conecta');
    expect(companias[6], 'Cinemex');
    expect(companias[7], 'Cinemex');
    expect(companias[8], companias[9]);
    expect(companias[10], 'Free Fire');
    expect(companias[11], 'Caliente');
    expect(companias[12], 'Totalplay');
    expect(companias[13], 'Xbox');
    expect(companias[14], isNot(companias[15]));
    expect(companias[16], isNot(companias[17]));
    expect(companias[18], 'Soriana Movil');
    expect(companias[19], 'On Internet');
    expect(companias[20], 'Razer Gold');
    expect(companias[22], 'Airalo');
  });

  test('el tipo de servicio combina el proveedor y la categoría de PuntoRed', () {
    TipoServicio tipo(String servicio, int categoria) =>
        TipoServicio.clasificar(idCategoria: categoria, servicio: servicio);

    expect(tipo('Telcel Datos', 2), TipoServicio.telefoniaMovil);
    expect(tipo('ABIB', 13), TipoServicio.telefoniaMovil);
    expect(tipo('Aportacion AFORE', 1), TipoServicio.finanzas);
    expect(tipo('Internet para el Bienestar', 13), TipoServicio.internet);
    expect(tipo('Telmex', 5), TipoServicio.internet);
    expect(tipo('IZZI Telecom', 5), TipoServicio.internet);
    expect(tipo('SKY - VeTv', 5), TipoServicio.television);
    expect(tipo('CFE', 5), TipoServicio.luzYGas);
    expect(tipo('Naturgy (Gas Natural)', 5), TipoServicio.luzYGas);
    expect(tipo('Universidad Insurgentes', 5), TipoServicio.educacion);
    expect(tipo('Netflix', 10), TipoServicio.streaming);
    expect(tipo('Kaspersky Internet Security', 10), TipoServicio.software);
    expect(tipo('MVNO Airalo', 10), TipoServicio.telefoniaMovil);
    expect(tipo('Amazon', 10), TipoServicio.tarjetasRegalo);
    expect(tipo('Xbox Game Pass Core', 11), TipoServicio.videojuegos);
    expect(tipo('Cinepolis VIP', 11), TipoServicio.diversion);
    expect(tipo('SIAPA (Guadalajara)', 15), TipoServicio.agua);
    expect(tipo('Pasaportes de Cuautitlan Izcalli', 7), TipoServicio.gobierno);
    expect(tipo('Televia', 18), TipoServicio.transporte);
    expect(tipo('MoonFlow', 50), TipoServicio.otros);
  });

  group('Pago', () {
    test(
      'solo APLICADO es exitoso; los estados intermedios quedan sin confirmar',
      () {
        expect(EstatusPago.de('APLICADO').esExitoso, isTrue);
        expect(EstatusPago.de('RECHAZADO').esRechazado, isTrue);
        for (final valor in [
          'PENDIENTE',
          'EN_CONCILIACION',
          'REVISION_MANUAL',
          'OTRO',
          null,
        ]) {
          expect(
            EstatusPago.de(valor).estaSinConfirmar,
            isTrue,
            reason: '$valor',
          );
        }
      },
    );

    test('lee el historial del backend', () {
      final pago = Pago.desdeJson({
        'idPago': 9,
        'estatus': 'EN_CONCILIACION',
        'idServicio': 10,
        'idProducto': 1,
        'servicio': 'TELCEL',
        'referencia': '5512345678',
        'monto': 100,
        'comision': 0,
        'total': 100,
        'mensaje': 'en verificación',
        'fechaOperacion': '2026-11-26T10:15:30.123',
        'fecha': '2026-11-26T10:16:00',
      });

      expect(pago.folio, 'Pago #9');
      expect(pago.fecha, DateTime(2026, 11, 26, 10, 15, 30, 123));
      expect(pago.estatus.etiqueta, 'En verificación');
    });
  });

  test('Sesion calcula su vencimiento y se guarda sin perder datos', () {
    final ahora = DateTime(2026, 11, 26, 10);
    final sesion = Sesion.desdeLogin({
      'clienteId': 7,
      'nombreCompleto': 'Zayda Vargas',
      'correo': 'zayda@correo.com',
      'numeroCuenta': '1000000001',
      'token': 'jwt',
      'expiraEnMinutos': 30,
    }, ahora: ahora);

    expect(sesion.estaVigente(ahora.add(const Duration(minutes: 29))), isTrue);
    expect(sesion.estaVigente(ahora.add(const Duration(minutes: 30))), isFalse);
    expect(Sesion.desdeJson(sesion.aJson()).expiraEn, sesion.expiraEn);
  });

  test('Sesion conserva el estado de activación 2FA devuelto por login', () {
    final sesion = Sesion.desdeLogin({
      'clienteId': 7,
      'nombreCompleto': 'Zayda Vargas',
      'correo': 'zayda@correo.com',
      'numeroCuenta': '1000000001',
      'token': 'jwt',
      'expiraEnMinutos': 30,
      'segundoFactorActivo': false,
    });

    expect(sesion.segundoFactorActivo, isFalse);
    expect(Sesion.desdeJson(sesion.aJson()).segundoFactorActivo, isFalse);
  });
}

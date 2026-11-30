import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_app/core/session/session_store.dart';
import 'package:gestopago_app/data/models/sesion.dart';

void main() {
  test('solo Android nativo usa almacenamiento persistente', () {
    expect(
      crearAlmacenSesion(esWeb: false, plataforma: TargetPlatform.android),
      isA<SecureSessionStore>(),
    );
    expect(
      crearAlmacenSesion(esWeb: true, plataforma: TargetPlatform.android),
      isA<SessionStoreEnMemoria>(),
    );
    expect(
      crearAlmacenSesion(esWeb: false, plataforma: TargetPlatform.iOS),
      isA<SessionStoreEnMemoria>(),
    );
  });

  test('el almacenamiento en memoria conserva y elimina sesión', () async {
    final almacen = SessionStoreEnMemoria();
    final sesion = Sesion(
      clienteId: 7,
      nombreCompleto: 'Zayda Vargas',
      correo: 'zayda@correo.com',
      numeroCuenta: '1000000001',
      token: 'token',
      expiraEn: DateTime(2030),
    );

    await almacen.guardar(sesion);
    expect(await almacen.leer(), same(sesion));

    await almacen.borrar();
    expect(await almacen.leer(), isNull);
  });
}

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import 'totp.dart';

/// Permite autorizar pagos con la huella del celular. Al activarla se guarda la clave del segundo factor
/// en el almacenamiento seguro del dispositivo; para pagar, la huella desbloquea esa clave y la app genera
/// el mismo código de 6 dígitos que la app autenticadora. Es opcional y se activa por dispositivo.
class AutorizacionBiometrica {
  AutorizacionBiometrica({LocalAuthentication? autenticacion, FlutterSecureStorage? almacen, DateTime Function()? reloj})
      : _autenticacion = autenticacion ?? LocalAuthentication(),
        _almacen = almacen ?? const FlutterSecureStorage(),
        _reloj = reloj ?? DateTime.now;

  final LocalAuthentication _autenticacion;
  final FlutterSecureStorage _almacen;
  final DateTime Function() _reloj;

  static String _clave(int clienteId) => 'gestopago.huella.$clienteId';

  Future<bool> disponible() async {
    if (kIsWeb) {
      return false;
    }
    try {
      return await _autenticacion.isDeviceSupported() && await _autenticacion.canCheckBiometrics;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> activada(int clienteId) async {
    try {
      return await _almacen.read(key: _clave(clienteId)) != null;
    } on Exception {
      return false;
    }
  }

  /// Pide la huella para confirmar y guarda la clave. Devuelve el primer código para activar el 2FA.
  Future<String?> activar(int clienteId, String secreto) async {
    if (!await _confirmar('Confirma tu huella para usarla al pagar')) {
      return null;
    }
    await _almacen.write(key: _clave(clienteId), value: secreto);
    return Totp.generar(secreto, _reloj());
  }

  Future<void> desactivar(int clienteId) => _almacen.delete(key: _clave(clienteId));

  /// Código de 6 dígitos para autorizar un pago, solo si la huella se confirma.
  Future<String?> codigoParaPagar(int clienteId) async {
    final secreto = await _almacen.read(key: _clave(clienteId));
    if (secreto == null || !await _confirmar('Autoriza el pago con tu huella')) {
      return null;
    }
    return Totp.generar(secreto, _reloj());
  }

  Future<bool> _confirmar(String motivo) async {
    try {
      return await _autenticacion.authenticate(localizedReason: motivo, biometricOnly: true);
    } on PlatformException {
      return false;
    } on LocalAuthException {
      return false;
    }
  }
}

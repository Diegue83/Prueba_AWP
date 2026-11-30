import '../../core/api/api_client.dart';
import '../models/cuenta.dart';

class CuentaRepository {
  const CuentaRepository(this._api);

  final ApiClient _api;

  Future<Saldo> consultarSaldo(String numeroCuenta) async {
    final respuesta = await _api.post(
      '/cuentas/saldo',
      cuerpo: {'numeroCuenta': numeroCuenta},
    );
    return Saldo.desdeJson(respuesta.datosComoMapa);
  }

  Future<RegistroSegundoFactor> registrarSegundoFactor() async {
    final respuesta = await _api.post('/2fa/registro');
    return RegistroSegundoFactor.desdeJson(respuesta.datosComoMapa);
  }

  Future<String> activarSegundoFactor(String codigo) async {
    final respuesta = await _api.post(
      '/2fa/activar',
      cuerpo: {'codigo': codigo},
    );
    return respuesta.mensaje;
  }

  Future<void> verificarSegundoFactor(String codigo) async {
    await _api.post('/2fa/verificar', cuerpo: {'codigo': codigo});
  }

  Future<String> obtenerSecretoParaDispositivo(String codigo) async {
    final respuesta = await _api.post(
      '/2fa/secreto-dispositivo',
      cuerpo: {'codigo': codigo},
    );
    final secreto = respuesta.datos;
    if (secreto is! String || secreto.isEmpty) {
      throw const FormatException(
        'El servidor no devolvió el secreto TOTP del dispositivo',
      );
    }
    return secreto;
  }
}

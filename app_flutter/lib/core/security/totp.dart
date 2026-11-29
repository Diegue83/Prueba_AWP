import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Códigos TOTP (RFC 6238) iguales a los del backend: HMAC-SHA1, pasos de 30 s y 6 dígitos.
class Totp {
  const Totp._();

  static const _alfabeto = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

  static String generar(String secretoBase32, DateTime momento, {int digitos = 6, int segundosPorPaso = 30}) {
    final paso = momento.toUtc().millisecondsSinceEpoch ~/ 1000 ~/ segundosPorPaso;
    final mensaje = ByteData(8)..setInt64(0, paso);
    final hash = Hmac(sha1, decodificarBase32(secretoBase32)).convert(mensaje.buffer.asUint8List()).bytes;
    final desplazamiento = hash[hash.length - 1] & 0x0f;
    final binario = ((hash[desplazamiento] & 0x7f) << 24) |
        ((hash[desplazamiento + 1] & 0xff) << 16) |
        ((hash[desplazamiento + 2] & 0xff) << 8) |
        (hash[desplazamiento + 3] & 0xff);
    var modulo = 1;
    for (var i = 0; i < digitos; i++) {
      modulo *= 10;
    }
    return (binario % modulo).toString().padLeft(digitos, '0');
  }

  static Uint8List decodificarBase32(String texto) {
    final limpio = texto.toUpperCase().replaceAll(RegExp(r'[\s=-]'), '');
    final salida = <int>[];
    var acumulado = 0;
    var bits = 0;
    for (final caracter in limpio.split('')) {
      final valor = _alfabeto.indexOf(caracter);
      if (valor < 0) {
        throw FormatException('Carácter base32 inválido: $caracter');
      }
      acumulado = (acumulado << 5) | valor;
      bits += 5;
      if (bits >= 8) {
        bits -= 8;
        salida.add((acumulado >> bits) & 0xff);
      }
    }
    return Uint8List.fromList(salida);
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_app/app/tema.dart';

void main() {
  test('el AppBar es cuadrado y no personaliza la barra de estado', () {
    final theme = Tema.claro();
    final appBar = theme.appBarTheme;

    expect(appBar.shape, isNull);
    expect(appBar.titleTextStyle?.fontSize, 19);
    expect(appBar.systemOverlayStyle, isNull);
  });
}

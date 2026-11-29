import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_app/core/config/app_config.dart';

void main() {
  test('usa por defecto el backend desplegado', () {
    expect(AppConfig.apiBaseUrl, 'https://prueba-awp-1.onrender.com');
  });
}

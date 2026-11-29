/// La URL del backend se define al compilar: `--dart-define=API_BASE_URL=https://...`.
/// Sin ella se usa el backend desplegado.
class AppConfig {
  const AppConfig._();

  static const String _definida = String.fromEnvironment('API_BASE_URL');
  static const String _urlPredeterminada = 'https://prueba-awp-1.onrender.com';

  static String get apiBaseUrl {
    final url = _definida.isNotEmpty ? _definida : _urlPredeterminada;
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  static const Duration tiempoEspera = Duration(seconds: 30);

  /// sendTx puede tardar hasta 62 s antes de que el backend consulte confirmTx.
  static const Duration tiempoEsperaPago = Duration(seconds: 90);

  static String logoServicio(int idServicio) => '$apiBaseUrl/productos/servicios/$idServicio/logo';

  static String ayudaReferencia(int idServicio) =>
      '$apiBaseUrl/productos/servicios/$idServicio/ayuda-referencia';
}

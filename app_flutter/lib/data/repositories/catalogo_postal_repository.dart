import '../../core/api/api_client.dart';
import '../models/codigo_postal.dart';

class CatalogoPostalRepository {
  const CatalogoPostalRepository(this._api);

  final ApiClient _api;

  Future<CodigoPostal> consultar(String codigoPostal) async {
    final respuesta = await _api.get(
      '/catalogos/codigos-postales/$codigoPostal',
    );
    return CodigoPostal.desdeJson(respuesta.datosComoMapa);
  }
}

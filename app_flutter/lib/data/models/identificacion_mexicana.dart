class IdentificacionMexicana {
  const IdentificacionMexicana._();

  static const Map<String, String> _clavesEstado = {
    'AGUASCALIENTES': 'AS',
    'BAJA CALIFORNIA': 'BC',
    'BAJA CALIFORNIA SUR': 'BS',
    'CAMPECHE': 'CC',
    'COAHUILA': 'CL',
    'COAHUILA DE ZARAGOZA': 'CL',
    'COLIMA': 'CM',
    'CHIAPAS': 'CS',
    'CHIHUAHUA': 'CH',
    'CIUDAD DE MEXICO': 'DF',
    'DISTRITO FEDERAL': 'DF',
    'DURANGO': 'DG',
    'GUANAJUATO': 'GT',
    'GUERRERO': 'GR',
    'HIDALGO': 'HG',
    'JALISCO': 'JC',
    'MEXICO': 'MC',
    'ESTADO DE MEXICO': 'MC',
    'MICHOACAN': 'MN',
    'MICHOACAN DE OCAMPO': 'MN',
    'MORELOS': 'MS',
    'NAYARIT': 'NT',
    'NUEVO LEON': 'NL',
    'OAXACA': 'OC',
    'PUEBLA': 'PL',
    'QUERETARO': 'QT',
    'QUINTANA ROO': 'QR',
    'SAN LUIS POTOSI': 'SP',
    'SINALOA': 'SL',
    'SONORA': 'SR',
    'TABASCO': 'TC',
    'TAMAULIPAS': 'TS',
    'TLAXCALA': 'TL',
    'VERACRUZ': 'VZ',
    'VERACRUZ DE IGNACIO DE LA LLAVE': 'VZ',
    'YUCATAN': 'YN',
    'ZACATECAS': 'ZS',
  };

  static String? rfcPrefijo({
    required String nombre,
    required String? segundoNombre,
    required String apellidoPaterno,
    required String apellidoMaterno,
    required DateTime? fechaNacimiento,
  }) {
    if (nombre.trim().isEmpty ||
        apellidoPaterno.trim().isEmpty ||
        apellidoMaterno.trim().isEmpty ||
        fechaNacimiento == null) {
      return null;
    }
    final primerNombre = _primerNombre(nombre, segundoNombre);
    final clave = _letras(
      nombre: primerNombre,
      paterno: apellidoPaterno,
      materno: apellidoMaterno,
    );
    return '$clave${_fecha(fechaNacimiento)}';
  }

  static String? curpPrefijo({
    required String nombre,
    required String? segundoNombre,
    required String apellidoPaterno,
    required String apellidoMaterno,
    required DateTime? fechaNacimiento,
    required String? sexo,
    required String? estado,
  }) {
    if (nombre.trim().isEmpty ||
        apellidoPaterno.trim().isEmpty ||
        apellidoMaterno.trim().isEmpty ||
        fechaNacimiento == null ||
        sexo == null ||
        estado == null) {
      return null;
    }
    final claveEstado = _clavesEstado[_normalizar(estado)];
    if (claveEstado == null) {
      return null;
    }
    final primerNombre = _primerNombre(nombre, segundoNombre);
    final letras = _letras(
      nombre: primerNombre,
      paterno: apellidoPaterno,
      materno: apellidoMaterno,
    );
    final sexoCurp = switch (sexo) {
      'MUJER' => 'M',
      'HOMBRE' => 'H',
      _ => 'X',
    };
    final consonantes = [
      _consonanteInterna(apellidoPaterno),
      _consonanteInterna(apellidoMaterno),
      _consonanteInterna(primerNombre),
    ].join();
    final diferenciador = fechaNacimiento.year < 2000 ? '0' : 'A';
    return '$letras${_fecha(fechaNacimiento)}$sexoCurp$claveEstado$consonantes$diferenciador';
  }

  static String _letras({
    required String nombre,
    required String paterno,
    required String materno,
  }) {
    final paternoLimpio = _normalizar(paterno);
    final maternoLimpio = _normalizar(materno);
    final nombreLimpio = _normalizar(nombre);
    final primeraVocal = RegExp('[AEIOU]').firstMatch(paternoLimpio);
    return '${_primera(paternoLimpio)}'
        '${primeraVocal == null ? 'X' : paternoLimpio[primeraVocal.start]}'
        '${_primera(maternoLimpio)}'
        '${_primera(nombreLimpio)}';
  }

  static String _primerNombre(String nombre, String? segundoNombre) {
    final primero = nombre.trim().split(RegExp(r'\s+')).first;
    final normalizado = _normalizar(primero);
    final haySegundo = (segundoNombre ?? '').trim().isNotEmpty;
    if (haySegundo && (normalizado == 'JOSE' || normalizado == 'MARIA')) {
      return segundoNombre!.trim().split(RegExp(r'\s+')).first;
    }
    return primero;
  }

  static String _consonanteInterna(String palabra) {
    final letras = _normalizar(palabra);
    for (var i = 1; i < letras.length; i++) {
      if (RegExp('[BCDFGHJKLMNÑPQRSTVWXYZ]').hasMatch(letras[i])) {
        return letras[i] == 'Ñ' ? 'X' : letras[i];
      }
    }
    return 'X';
  }

  static String _primera(String texto) {
    if (texto.isEmpty) {
      return 'X';
    }
    return texto[0] == 'Ñ' ? 'X' : texto[0];
  }

  static String _fecha(DateTime fecha) =>
      '${(fecha.year % 100).toString().padLeft(2, '0')}'
      '${fecha.month.toString().padLeft(2, '0')}'
      '${fecha.day.toString().padLeft(2, '0')}';

  static String _normalizar(String texto) => texto
      .trim()
      .toUpperCase()
      .replaceAll(RegExp('[ÁÀÄÂ]'), 'A')
      .replaceAll(RegExp('[ÉÈËÊ]'), 'E')
      .replaceAll(RegExp('[ÍÌÏÎ]'), 'I')
      .replaceAll(RegExp('[ÓÒÖÔ]'), 'O')
      .replaceAll(RegExp('[ÚÙÜÛ]'), 'U');
}

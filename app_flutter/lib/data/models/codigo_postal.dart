class CodigoPostal {
  const CodigoPostal({
    required this.codigoPostal,
    required this.municipio,
    required this.ciudad,
    required this.estado,
    required this.pais,
    required this.colonias,
  });

  factory CodigoPostal.desdeJson(Map<String, dynamic> json) => CodigoPostal(
    codigoPostal: json['codigoPostal'] as String? ?? '',
    municipio: json['municipio'] as String? ?? '',
    ciudad: json['ciudad'] as String? ?? '',
    estado: json['estado'] as String? ?? '',
    pais: json['pais'] as String? ?? 'México',
    colonias: (json['colonias'] as List? ?? const [])
        .map((valor) => valor.toString())
        .toList(),
  );

  final String codigoPostal;
  final String municipio;
  final String ciudad;
  final String estado;
  final String pais;
  final List<String> colonias;
}

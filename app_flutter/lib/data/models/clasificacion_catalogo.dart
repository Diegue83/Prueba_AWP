import 'package:flutter/material.dart';

/// Clasificación general del catálogo, independiente de los nombres de `servicio`.
///
/// `idCatTipoServicio` de PuntoRed mezcla tipos muy distintos (la categoría 5 "Pago de servicios"
/// incluye luz, gas, internet, televisión y colegiaturas; la 10 incluye streaming, antivirus y
/// tarjetas de regalo), así que primero se reconoce al proveedor por su nombre y solo si no se
/// identifica se usa la categoría de PuntoRed.
class TipoServicio {
  const TipoServicio(this.id, this.nombre, this.icono);

  final String id;
  final String nombre;
  final IconData icono;

  static const telefoniaMovil = TipoServicio('movil', 'Telefonía móvil', Icons.phone_android);
  static const internet = TipoServicio('internet', 'Internet y telefonía fija', Icons.wifi);
  static const television = TipoServicio('tv', 'Televisión', Icons.tv);
  static const luzYGas = TipoServicio('energia', 'Luz y gas', Icons.bolt);
  static const agua = TipoServicio('agua', 'Agua', Icons.water_drop);
  static const gobierno = TipoServicio('gobierno', 'Gobierno e impuestos', Icons.account_balance);
  static const educacion = TipoServicio('educacion', 'Educación', Icons.school);
  static const finanzas = TipoServicio('finanzas', 'Finanzas y créditos', Icons.savings);
  static const ventaPorCatalogo = TipoServicio('catalogo', 'Venta por catálogo', Icons.menu_book);
  static const streaming = TipoServicio('streaming', 'Streaming y suscripciones', Icons.play_circle);
  static const videojuegos = TipoServicio('videojuegos', 'Videojuegos', Icons.sports_esports);
  static const diversion = TipoServicio('diversion', 'Cine y diversión', Icons.local_activity);
  static const software = TipoServicio('software', 'Software y seguridad', Icons.security);
  static const tarjetasRegalo = TipoServicio('regalo', 'Tarjetas de regalo', Icons.card_giftcard);
  static const transporte = TipoServicio('transporte', 'Transporte y peaje', Icons.directions_car);
  static const apuestas = TipoServicio('apuestas', 'Juegos y sorteos', Icons.casino);
  static const otros = TipoServicio('otros', 'Otros servicios', Icons.category);

  /// Reglas por nombre del proveedor, en orden de prioridad.
  static final List<(RegExp, TipoServicio)> _porNombre = [
    (RegExp(r'universidad|colegio|bachillerato|escuela'), educacion),
    (RegExp(r'kaspersky|norton|mcafee|bitdefender|microsoft office|facturafiel'), software),
    (RegExp(r'netflix|spotify|prime video|\bvix\b|youtube|tinder|disney|\bhbo\b|deezer'), streaming),
    (RegExp(r'xbox|playstation|nintendo|roblox|fortnite|free fire|minecraft|blizzard|razer|call of duty'), videojuegos),
    (RegExp(r'gobierno|municipio|pasaporte'), gobierno),
    (RegExp(r'\bcfe\b|\bgas\b|maxigas|naturgy'), luzYGas),
    (RegExp(r'\bsky\b|vetv|\bdish\b|startv|stargo|nettv|mvshub'), television),
    (RegExp(r'internet|telmex|axtel|totalplay|\bizzi\b|megacable|hughesnet|inphonity|bluetelecom|\bwizz\b|mi-?fi|\bhogar\b'),
        internet),
    (RegExp(r'afore|\bsar\b|infonavit|credito|sofipa|payjoy|mobofacil|montepio|puntopay|keepcash|traspaso|soterex|reparticion'),
        finanzas),
    (RegExp(r'ecobici|televia|\bpase\b|omnibus|estrella blanca|tufesa|easytrip'), transporte),
    (RegExp(r'airalo|\bmvno\b|big conecta'), telefoniaMovil),
    (RegExp(r'cine|acuario|parque|kataplum|recorcholis|sealand|hasbro'), diversion),
  ];

  static TipoServicio clasificar({required int idCategoria, required String servicio}) {
    final nombre = sinAcentos(servicio.toLowerCase());
    for (final (patron, tipo) in _porNombre) {
      if (patron.hasMatch(nombre)) {
        return tipo;
      }
    }
    return switch (idCategoria) {
      1 || 2 || 3 || 4 || 6 || 12 || 13 || 17 => telefoniaMovil,
      7 => gobierno,
      8 || 14 => finanzas,
      9 => ventaPorCatalogo,
      10 => tarjetasRegalo,
      11 => diversion,
      15 => agua,
      16 => apuestas,
      18 => transporte,
      19 => internet,
      _ => otros,
    };
  }
}

/// Agrupa las variantes de un mismo proveedor ("Telcel Datos", "Telcel Pospago"…) bajo una compañía.
class Companias {
  const Companias._();

  static final RegExp _variante = RegExp(
    r'\s+(?:(?:pre|pos|post)[\s-]*pago|'
    r'paquetes(?:\s+(?:de\s+datos|amigo))?|amigo\s+entretenimiento|datos|'
    r'telefon[ií]a\s+m[oó]vil|'
    r'internet(?:\s+(?:en\s+casa|port[aá]til|hogar(?:\s*-\s*negocios)?|prepagado|m[oó]vil))?|'
    r'port[aá]til|mi-?fi|hogar|dulcer[ií]a|platino|premium|tradicional|imax|vip|gold|\+|'
    r'game\s*pass(?:\s+(?:core|ultimate))?|switch\s+online|e-?shop|'
    r'cloud\s+password\s+manager|internet\s+security|music)$',
    caseSensitive: false,
  );

  static const Map<String, String> _alias = {
    'att': 'AT&T',
    'enlacetotalplayempresarial': 'Totalplay',
    'gobiernodecdmx': 'Gobierno de la Ciudad de Mexico',
    'tpgocredito': 'TP Go',
    'tpgodelivery': 'TP Go',
  };

  /// Nombre comercial del servicio sin marcas que nunca son parte de la compañía:
  /// "(usuarios Telcel)", "UPA by …", el prefijo "MVNO" o el dominio web.
  static String limpiar(String servicio) {
    var nombre = servicio.trim();
    final alias = _alias[clave(nombre)];
    if (alias != null) {
      return alias;
    }
    nombre = nombre
        .replaceFirst(RegExp(r'\s*\(usuarios\s+telcel\)$', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^mvno\s+', caseSensitive: false), '');
    final marca = RegExp(r'\bby\s+(.+)$', caseSensitive: false).firstMatch(nombre);
    if (marca != null) {
      nombre = marca.group(1)!;
    }
    nombre = nombre.replaceFirst(RegExp(r'\.(?:mx|com)$', caseSensitive: false), '').replaceAll(RegExp(r'\s+'), ' ');
    return _alias[clave(nombre)] ?? nombre;
  }

  /// [limpiar] y además sin la variante del plan ("Telcel Pospago" → "Telcel").
  static String base(String servicio) {
    var nombre = limpiar(servicio);
    String anterior;
    do {
      anterior = nombre;
      nombre = nombre.replaceFirst(_variante, '').trim();
    } while (nombre != anterior && nombre.isNotEmpty);
    if (nombre.isEmpty) {
      return limpiar(servicio);
    }
    return _alias[clave(nombre)] ?? nombre;
  }

  /// Compañía de cada servicio, decidida con todo el catálogo:
  /// - la variante solo se quita si el nombre resultante lo comparte otro servicio o existe como
  ///   servicio propio ("Telcel Datos" → "Telcel"), así "On Internet" o "Razer Gold" no se recortan;
  /// - si la primera palabra es por sí misma una compañía del catálogo, se agrupa con ella
  ///   ("Netwey Movil" → "Netwey").
  static Map<int, String> asignar(Map<int, String> nombrePorServicio) {
    final limpios = {for (final e in nombrePorServicio.entries) e.key: limpiar(e.value)};
    final propios = {for (final nombre in limpios.values) clave(nombre)};
    final usosDeBase = <String, int>{};
    for (final nombre in nombrePorServicio.values) {
      usosDeBase.update(clave(base(nombre)), (n) => n + 1, ifAbsent: () => 1);
    }
    final elegidos = limpios.map((idServicio, limpio) {
      final candidato = base(nombrePorServicio[idServicio]!);
      final claveCandidato = clave(candidato);
      final compartido = (usosDeBase[claveCandidato] ?? 0) > 1 || propios.contains(claveCandidato);
      return MapEntry(idServicio, compartido ? candidato : limpio);
    });
    final porClave = <String, String>{};
    for (final nombre in elegidos.values) {
      porClave.putIfAbsent(clave(nombre), () => nombre);
    }
    return elegidos.map((idServicio, nombre) {
      final palabras = nombre.split(' ');
      if (palabras.length > 1) {
        final primera = porClave[clave(palabras.first)];
        if (primera != null) {
          return MapEntry(idServicio, primera);
        }
      }
      return MapEntry(idServicio, porClave[clave(nombre)]!);
    });
  }

  static String clave(String nombre) =>
      sinAcentos(nombre.toLowerCase()).replaceAll(RegExp(r'[^a-z0-9ñ]'), '');
}

String sinAcentos(String texto) => texto
    .replaceAll(RegExp('[áà]'), 'a')
    .replaceAll(RegExp('[éè]'), 'e')
    .replaceAll(RegExp('[íì]'), 'i')
    .replaceAll(RegExp('[óò]'), 'o')
    .replaceAll(RegExp('[úùü]'), 'u');

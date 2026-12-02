import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/router.dart';
import '../../core/format/formato.dart';
import '../../data/models/clasificacion_catalogo.dart';
import '../../data/models/producto.dart';
import '../../data/repositories/catalogo_repository.dart';
import '../../shared/widgets/estados.dart';
import '../../shared/widgets/logo_servicio.dart';

class CatalogoPage extends StatefulWidget {
  const CatalogoPage({super.key});

  @override
  State<CatalogoPage> createState() => _CatalogoPageState();
}

class _CatalogoPageState extends State<CatalogoPage> {
  late Future<List<Servicio>> _servicios = _cargar();
  String _busqueda = '';
  String? _tipoServicio;
  String? _compania;

  Future<List<Servicio>> _cargar({bool forzar = false}) =>
      context.read<CatalogoRepository>().consultarServicios(forzar: forzar);

  Future<void> _recargar() async {
    final futuro = _cargar(forzar: true);
    setState(() => _servicios = futuro);
    await futuro.catchError((_) => <Servicio>[]);
  }

  /// Servicios del tipo elegido (y de la compañía, si [incluirCompania]) que coinciden con la búsqueda.
  List<Servicio> _filtrar(
    List<Servicio> servicios, {
    bool incluirCompania = true,
  }) {
    final texto = _busqueda.trim().toLowerCase();
    return servicios.where((s) {
      final coincideTipo = _tipoServicio == null || s.tipo.id == _tipoServicio;
      final coincideCompania =
          !incluirCompania || _compania == null || s.compania == _compania;
      final coincideTexto =
          texto.isEmpty ||
          s.nombre.toLowerCase().contains(texto) ||
          s.compania.toLowerCase().contains(texto) ||
          s.tipo.nombre.toLowerCase().contains(texto) ||
          s.productos.any((p) => p.producto.toLowerCase().contains(texto));
      return coincideTipo && coincideCompania && coincideTexto;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pago')),
      body: FutureBuilder<List<Servicio>>(
        future: _servicios,
        builder: (context, foto) {
          if (foto.connectionState != ConnectionState.done) {
            return const VistaCargando(
              mensaje: 'Cargando catálogo de GestoPago…',
            );
          }
          if (foto.hasError) {
            return VistaError(error: foto.error!, alReintentar: _recargar);
          }
          final servicios = foto.data!;
          if (servicios.isEmpty) {
            return VistaMensaje(
              icono: Icons.inventory_2_outlined,
              titulo: 'El catálogo está vacío',
              mensaje:
                  'GestoPago aún no ha publicado productos para este distribuidor.',
              accion: FilledButton.tonal(
                onPressed: _recargar,
                child: const Text('Reintentar'),
              ),
            );
          }
          final tiposPorId = <String, TipoServicio>{
            for (final servicio in servicios) servicio.tipo.id: servicio.tipo,
          };
          final mostrarTienda = MediaQuery.sizeOf(context).width >= 840;
          final tiposServicio = tiposPorId.values.toList()
            ..sort((a, b) => a.nombre.compareTo(b.nombre));
          final companias =
              {
                  for (final servicio in _filtrar(
                    servicios,
                    incluirCompania: false,
                  ))
                    servicio.compania,
                }.toList()
                ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
          final visibles = _filtrar(servicios);
          return RefreshIndicator(
            onRefresh: _recargar,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1120),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SearchBar(
                              hintText: 'Buscar categoría, compañía o producto',
                              leading: const Icon(Icons.search),
                              elevation: const WidgetStatePropertyAll(0),
                              onChanged: (valor) =>
                                  setState(() => _busqueda = valor),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              '1. Tipo de servicio',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 48,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: [
                                  _Filtro(
                                    etiqueta: 'Todos',
                                    icono: Icons.apps,
                                    seleccionado: _tipoServicio == null,
                                    alSeleccionar: () => setState(() {
                                      _tipoServicio = null;
                                      _compania = null;
                                    }),
                                  ),
                                  for (final tipo in tiposServicio)
                                    _Filtro(
                                      etiqueta: tipo.nombre,
                                      icono: tipo.icono,
                                      seleccionado:
                                          _tipoServicio == tipo.id,
                                      alSeleccionar: () => setState(() {
                                        _tipoServicio =
                                            _tipoServicio == tipo.id
                                            ? null
                                            : tipo.id;
                                        _compania = null;
                                      }),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '2. Compañía',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                ),
                                Text(
                                  '${companias.length} disponibles',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 48,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: [
                                  _Filtro(
                                    etiqueta: 'Todas',
                                    icono: Icons.storefront_outlined,
                                    seleccionado: _compania == null,
                                    alSeleccionar: () =>
                                        setState(() => _compania = null),
                                  ),
                                  for (final compania in companias)
                                    _Filtro(
                                      etiqueta: compania,
                                      icono: Icons.storefront_outlined,
                                      seleccionado: _compania == compania,
                                      alSeleccionar: () => setState(
                                        () => _compania = _compania == compania
                                            ? null
                                            : compania,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Servicios disponibles',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                ),
                                Text(
                                  '${visibles.length} resultados',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (visibles.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: VistaMensaje(
                      icono: Icons.search_off,
                      titulo: 'Sin resultados para tu búsqueda',
                    ),
                  )
                else if (mostrarTienda)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 340,
                            mainAxisExtent: 264,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                          ),
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => _TarjetaTienda(
                          key: ValueKey(
                            'servicio-${visibles[i].idServicio}',
                          ),
                          servicio: visibles[i],
                        ),
                        childCount: visibles.length,
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: 1120,
                            ),
                            child: _TarjetaServicio(
                              key: ValueKey(
                                'servicio-${visibles[i].idServicio}',
                              ),
                              servicio: visibles[i],
                              mostrarSeparador: i < visibles.length - 1,
                            ),
                          ),
                        ),
                        childCount: visibles.length,
                      ),
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Filtro extends StatelessWidget {
  const _Filtro({
    required this.etiqueta,
    required this.icono,
    required this.seleccionado,
    required this.alSeleccionar,
  });

  final String etiqueta;
  final IconData icono;
  final bool seleccionado;
  final VoidCallback alSeleccionar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: FilterChip(
        avatar: Icon(icono, size: 18),
        label: Text(etiqueta),
        selected: seleccionado,
        showCheckmark: false,
        onSelected: (_) => alSeleccionar(),
      ),
    );
  }
}

class _TarjetaServicio extends StatelessWidget {
  const _TarjetaServicio({
    super.key,
    required this.servicio,
    required this.mostrarSeparador,
  });

  final Servicio servicio;
  final bool mostrarSeparador;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final detalle = _detalleServicio(servicio);
    return Column(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => context.go(Rutas.servicio(servicio.idServicio)),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            child: Row(
              children: [
                LogoServicio(
                  idServicio: servicio.idServicio,
                  nombre: servicio.nombre,
                  tamano: 44,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        servicio.nombre,
                        style: tema.textTheme.titleSmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        detalle,
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: tema.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right,
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
        if (mostrarSeparador) const Divider(height: 1),
      ],
    );
  }
}

class _TarjetaTienda extends StatelessWidget {
  const _TarjetaTienda({super.key, required this.servicio});

  final Servicio servicio;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    void abrirServicio() =>
        context.go(Rutas.servicio(servicio.idServicio));

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: abrirServicio,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  LogoServicio(
                    idServicio: servicio.idServicio,
                    nombre: servicio.nombre,
                    tamano: 72,
                    rellenoInterior: 0,
                  ),
                  const Spacer(),
                  Flexible(
                    child: Chip(
                      avatar: Icon(servicio.tipo.icono, size: 16),
                      label: Text(
                        servicio.tipo.nombre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                servicio.compania,
                style: tema.textTheme.labelLarge?.copyWith(
                  color: tema.colorScheme.primary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Text(
                servicio.nombre,
                style: tema.textTheme.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              Text(
                _detalleServicio(servicio),
                style: tema.textTheme.bodySmall?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: abrirServicio,
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: const Text('Ver opciones'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _detalleServicio(Servicio servicio) {
  final primero = servicio.productos.first;
  if (primero.esRecarga) {
    return 'Desde ${Formato.moneda(primero.precio)}';
  }
  final opciones = servicio.productos.length;
  return '$opciones ${opciones == 1 ? 'opción' : 'opciones'} de pago';
}

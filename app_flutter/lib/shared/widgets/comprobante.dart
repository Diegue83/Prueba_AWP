import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/format/formato.dart';
import '../../data/models/pago.dart';
import '../../data/models/producto.dart';
import '../../data/repositories/catalogo_repository.dart';
import '../ticket/ticket.dart';
import 'estado_pago_chip.dart';
import 'logo_servicio.dart';

/// Ticket de la operación. Busca el producto en el catálogo para mostrar la leyenda del servicio
/// y sus teléfonos de aclaraciones.
class Comprobante extends StatefulWidget {
  const Comprobante({super.key, required this.pago});

  final Pago pago;

  @override
  State<Comprobante> createState() => _ComprobanteState();
}

class _ComprobanteState extends State<Comprobante> {
  late final Future<Producto?> _producto = _buscarProducto();

  Future<Producto?> _buscarProducto() async {
    final catalogo = context.read<CatalogoRepository>();
    try {
      await catalogo.consultarServicios();
    } on Exception {
      return null;
    }
    return catalogo.buscarProducto(widget.pago.idProducto);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Producto?>(
      future: _producto,
      builder: (context, foto) => _VistaTicket(
        ticket: Ticket(pago: widget.pago, producto: foto.data),
      ),
    );
  }
}

class _VistaTicket extends StatelessWidget {
  const _VistaTicket({required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final pago = ticket.pago;
    final motivo = ticket.motivoRechazo;
    final telefonos = ticket.telefonosAclaraciones;
    final etiquetaTotal = pago.estatus.esExitoso
        ? 'Total pagado'
        : pago.estatus.esRechazado
        ? 'Total no cobrado'
        : 'Total por confirmar';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                LogoServicio(
                  idServicio: pago.idServicio,
                  nombre: ticket.servicio,
                  tamano: 52,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ticket.servicio, style: tema.textTheme.titleMedium),
                      if (ticket.nombreProducto != null)
                        Text(
                          ticket.nombreProducto!,
                          style: tema.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                EstadoPagoChip(estatus: pago.estatus),
              ],
            ),
            const Divider(height: 28),
            Text(
              etiquetaTotal,
              textAlign: TextAlign.center,
              style: tema.textTheme.labelLarge?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              Formato.moneda(pago.total),
              textAlign: TextAlign.center,
              style: tema.textTheme.headlineMedium?.copyWith(
                color: tema.colorScheme.onSurface,
              ),
            ),
            const Divider(height: 28),
            _Dato(
              'Folio',
              pago.numAutorizacion ?? 'Sin folio del proveedor',
              copiable: pago.numAutorizacion != null,
            ),
            _Dato('Número de pago', '${pago.idPago}', copiable: true),
            _Dato('Referencia', pago.referencia ?? '—'),
            _Dato('Fecha', Formato.fechaHora(pago.fecha)),
            _Dato('Importe', Formato.moneda(pago.monto)),
            _Dato('Comisión', Formato.moneda(pago.comision)),
            if (pago.fechaActualizacion != null &&
                pago.fechaActualizacion != pago.fechaOperacion)
              _Dato(
                'Última actualización',
                Formato.fechaHora(pago.fechaActualizacion),
              ),
            if (motivo != null) ...[
              const SizedBox(height: 12),
              _Aviso(
                icono: pago.estatus.esRechazado
                    ? Icons.report_gmailerrorred
                    : Icons.schedule,
                titulo: pago.estatus.esRechazado
                    ? 'Motivo del rechazo'
                    : 'Estado de la operación',
                texto: motivo,
                error: pago.estatus.esRechazado,
              ),
            ],
            if (telefonos.isNotEmpty || ticket.leyenda != null) ...[
              const SizedBox(height: 12),
              Text(
                'Aclaraciones con ${ticket.servicio}',
                style: tema.textTheme.titleSmall,
              ),
              const SizedBox(height: 6),
              if (telefonos.isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final telefono in telefonos)
                      ActionChip(
                        avatar: const Icon(Icons.call, size: 18),
                        label: Text(telefono),
                        tooltip: 'Copiar $telefono',
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: telefono));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('$telefono copiado')),
                          );
                        },
                      ),
                  ],
                ),
              if (ticket.leyenda != null) ...[
                const SizedBox(height: 6),
                Text(ticket.leyenda!, style: tema.textTheme.bodySmall),
              ],
            ],
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => SharePlus.instance.share(
                ShareParams(
                  text: ticket.aTexto(),
                  subject: 'Ticket GestoPago #${pago.idPago}',
                ),
              ),
              icon: const Icon(Icons.share),
              label: const Text('Compartir ticket'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({
    required this.icono,
    required this.titulo,
    required this.texto,
    required this.error,
  });

  final IconData icono;
  final String titulo;
  final String texto;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final fondo = error ? colores.errorContainer : colores.tertiaryContainer;
    final color = error
        ? colores.onErrorContainer
        : colores.onTertiaryContainer;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: TextStyle(color: color, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(texto, style: TextStyle(color: color)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato(this.etiqueta, this.valor, {this.copiable = false});

  final String etiqueta;
  final String valor;
  final bool copiable;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              etiqueta,
              style: tema.textTheme.bodyMedium?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Flexible(
            child: SelectableText(
              valor,
              textAlign: TextAlign.end,
              style: tema.textTheme.bodyMedium,
            ),
          ),
          if (copiable)
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Copiar $etiqueta',
              icon: const Icon(Icons.copy, size: 18),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: valor));
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('$etiqueta copiado')));
              },
            ),
        ],
      ),
    );
  }
}

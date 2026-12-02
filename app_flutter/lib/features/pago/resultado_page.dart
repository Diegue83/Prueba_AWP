import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/router.dart';
import '../../core/api/api_exception.dart';
import '../../core/format/formato.dart';
import '../../data/models/pago.dart';
import '../../data/repositories/pago_repository.dart';
import '../../shared/widgets/comprobante.dart';
import '../../shared/widgets/estados.dart';

/// Paso 3: muestra lo que respondió el servicio. Solo APLICADO se presenta como pago exitoso.
class ResultadoPage extends StatefulWidget {
  const ResultadoPage({super.key, required this.pago});

  final Pago pago;

  @override
  State<ResultadoPage> createState() => _ResultadoPageState();
}

class _ResultadoPageState extends State<ResultadoPage> {
  late Pago _pago = widget.pago;
  bool _actualizando = false;

  Future<void> _actualizar() async {
    setState(() => _actualizando = true);
    try {
      final actual = await context.read<PagoRepository>().consultarPago(
        _pago.idPago,
      );
      setState(
        () => _pago = actual.conNombres(
          servicio: _pago.servicio,
          producto: _pago.producto,
          idServicio: _pago.idServicio,
          referencia: _pago.referencia,
        ),
      );
    } on ApiException catch (e) {
      if (mounted) {
        mostrarError(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => _actualizando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final estatus = _pago.estatus;
    final (icono, fondo, color, titulo, etiquetaImporte) = estatus.esExitoso
        ? (
            Icons.check,
            tema.colorScheme.primaryContainer,
            tema.colorScheme.onPrimaryContainer,
            'Pago exitoso',
            'Total pagado',
          )
        : estatus.esRechazado
        ? (
            Icons.close,
            tema.colorScheme.errorContainer,
            tema.colorScheme.onErrorContainer,
            'Pago rechazado',
            'Importe no cobrado',
          )
        : (
            Icons.schedule,
            tema.colorScheme.tertiaryContainer,
            tema.colorScheme.onTertiaryContainer,
            'Pago sin confirmar',
            'Total por confirmar',
          );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) {
          context.go(Rutas.catalogo);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Resultado'),
          automaticallyImplyLeading: false,
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ContenidoCentrado(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  Center(
                    child: Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        color: fondo,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icono, size: 44, color: color),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    titulo,
                    textAlign: TextAlign.center,
                    style: tema.textTheme.headlineSmall?.copyWith(color: color),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _pago.mensaje,
                    textAlign: TextAlign.center,
                    style: tema.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: tema.colorScheme.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: tema.colorScheme.outlineVariant,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          etiquetaImporte,
                          style: tema.textTheme.labelLarge?.copyWith(
                            color: tema.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          Formato.moneda(_pago.total),
                          style: tema.textTheme.headlineMedium?.copyWith(
                            color: tema.colorScheme.onSurface,
                          ),
                        ),
                        if (_pago.referencia != null) ...[
                          const SizedBox(height: 7),
                          Text(
                            'Referencia: ${_pago.referencia}',
                            textAlign: TextAlign.center,
                            style: tema.textTheme.bodySmall?.copyWith(
                              color: tema.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (estatus.estaSinConfirmar) ...[
                    const SizedBox(height: 8),
                    Text(
                      'No lo des por pagado todavía: el proveedor aún no confirma la operación. '
                      'Puedes consultar el estado aquí o en tu historial.',
                      textAlign: TextAlign.center,
                      style: tema.textTheme.bodyMedium?.copyWith(
                        color: tema.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Comprobante(pago: _pago),
                  const SizedBox(height: 24),
                  if (estatus.estaSinConfirmar) ...[
                    BotonConCarga(
                      texto: 'Consultar estado',
                      icono: Icons.refresh,
                      cargando: _actualizando,
                      alPresionar: _actualizar,
                    ),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton.icon(
                    onPressed: () => context.go(Rutas.historial),
                    icon: const Icon(Icons.receipt_long),
                    label: const Text('Ver historial'),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => context.go(Rutas.catalogo),
                    child: const Text('Volver a servicios'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

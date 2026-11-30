import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/config/app_config.dart';
import '../../core/format/formato.dart';
import '../../core/validation/validadores.dart';
import '../../data/models/producto.dart';
import '../../shared/widgets/estados.dart';
import '../../shared/widgets/logo_servicio.dart';
import 'flujo_pago.dart';

/// Paso 1 del pago: captura los datos requeridos y valida su formato.
class ReferenciaPage extends StatefulWidget {
  const ReferenciaPage({super.key, required this.producto});

  final Producto producto;

  @override
  State<ReferenciaPage> createState() => _ReferenciaPageState();
}

class _ReferenciaPageState extends State<ReferenciaPage> {
  final _formulario = GlobalKey<FormState>();
  final _referencia = TextEditingController();
  final _confirmacion = TextEditingController();
  late final _monto = TextEditingController(
    text: widget.producto.tieneMontoFijo
        ? widget.producto.precio.toStringAsFixed(2)
        : '',
  );
  Producto get _producto => widget.producto;

  @override
  void dispose() {
    _referencia.dispose();
    _confirmacion.dispose();
    _monto.dispose();
    super.dispose();
  }

  String _normalizar(String texto) => texto.trim().toUpperCase();

  void _continuar() {
    if (!_formulario.currentState!.validate()) {
      return;
    }
    final monto = double.parse(_monto.text.replaceAll(',', '').trim());
    context.push(
      Rutas.confirmar,
      extra: FlujoPago(
        producto: _producto,
        monto: monto,
        referencia: _producto.requiereReferencia
            ? _normalizar(_referencia.text)
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Datos del pago')),
      body: Form(
        autovalidateMode: AutovalidateMode.onUnfocus,
        key: _formulario,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ContenidoCentrado(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ResumenProducto(producto: _producto),
                  const SizedBox(height: 16),
                  if (_producto.requiereReferencia)
                    ..._camposReferencia()
                  else
                    _avisoCanjeable(),
                  const SizedBox(height: 16),
                  _campoMonto(),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _continuar,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Revisar y confirmar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _camposReferencia() {
    final esTelefono = _producto.pideTelefono;
    return [
      TextFormField(
        controller: _referencia,
        decoration: InputDecoration(
          labelText: esTelefono
              ? 'Número de teléfono'
              : 'Referencia del recibo',
          helperText: esTelefono
              ? '10 dígitos, sin espacios'
              : 'Tal como aparece en tu recibo',
          prefixIcon: Icon(esTelefono ? Icons.phone_iphone : Icons.qr_code_2),
          suffixIcon: esTelefono
              ? null
              : IconButton(
                  tooltip: '¿Dónde encuentro mi referencia?',
                  icon: const Icon(Icons.help_outline),
                  onPressed: () => _mostrarAyuda(context),
                ),
        ),
        keyboardType: esTelefono ? TextInputType.phone : TextInputType.text,
        textCapitalization: TextCapitalization.characters,
        maxLength: esTelefono ? 10 : 40,
        inputFormatters: [
          if (esTelefono) FilteringTextInputFormatter.digitsOnly,
          if (!esTelefono)
            FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9-]')),
        ],
        validator: esTelefono ? Validadores.telefono : Validadores.referencia,
      ),
      const SizedBox(height: 8),
      TextFormField(
        controller: _confirmacion,
        decoration: InputDecoration(
          labelText: esTelefono
              ? 'Confirma el número'
              : 'Confirma la referencia',
          prefixIcon: const Icon(Icons.done_all),
        ),
        keyboardType: esTelefono ? TextInputType.phone : TextInputType.text,
        textCapitalization: TextCapitalization.characters,
        maxLength: esTelefono ? 10 : 40,
        validator: (valor) =>
            _normalizar(valor ?? '') == _normalizar(_referencia.text)
            ? null
            : 'No coincide con el dato capturado',
      ),
    ];
  }

  Widget _avisoCanjeable() {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.card_giftcard),
        title: const Text('Este artículo no requiere referencia'),
        subtitle: const Text(
          'Recibirás el código o folio del proveedor al finalizar el pago.',
        ),
      ),
    );
  }

  Widget _campoMonto() {
    if (_producto.tieneMontoFijo) {
      return Card(
        child: ListTile(
          leading: const Icon(Icons.payments_outlined),
          title: const Text('Importe'),
          trailing: Text(
            Formato.moneda(_producto.precio),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      );
    }
    return TextFormField(
      controller: _monto,
      decoration: const InputDecoration(
        labelText: 'Importe a pagar',
        prefixText: r'$ ',
        helperText: 'El importe que indica tu recibo',
        prefixIcon: Icon(Icons.payments_outlined),
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
      validator: Validadores.monto,
    );
  }

  void _mostrarAyuda(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Dónde está mi referencia?'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 520),
          child: Image.network(
            AppConfig.ayudaReferencia(_producto.idServicio),
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Text(
              'Este proveedor no publicó una imagen de ayuda. Busca el número de cuenta, contrato o '
              'referencia impreso en tu recibo.',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }
}

class _ResumenProducto extends StatelessWidget {
  const _ResumenProducto({required this.producto});

  final Producto producto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            LogoServicio(
              idServicio: producto.idServicio,
              nombre: producto.servicio,
              tamano: 56,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(producto.servicio, style: tema.textTheme.titleMedium),
                  Text(producto.producto, style: tema.textTheme.bodyMedium),
                  if (producto.comision > 0)
                    Text(
                      'Comisión: ${Formato.moneda(producto.comision)}',
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: tema.colorScheme.onSurfaceVariant,
                      ),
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

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../app/router.dart';
import '../../core/api/api_exception.dart';
import '../../core/security/autorizacion_biometrica.dart';
import '../../core/session/session_controller.dart';
import '../../core/validation/validadores.dart';
import '../../data/models/cuenta.dart';
import '../../data/repositories/cuenta_repository.dart';
import '../../shared/widgets/estados.dart';

/// Registro obligatorio y activación del segundo factor TOTP para pagos.
class SegundoFactorPage extends StatefulWidget {
  const SegundoFactorPage({super.key});

  @override
  State<SegundoFactorPage> createState() => _SegundoFactorPageState();
}

class _SegundoFactorPageState extends State<SegundoFactorPage> {
  final _formulario = GlobalKey<FormState>();
  final _codigo = TextEditingController();
  RegistroSegundoFactor? _registro;
  int _paso = 0;
  bool _cargando = false;
  bool _activado = false;
  bool _yaActivo = false;
  ApiException? _error;

  int get _clienteId => context.read<SessionController>().sesion!.clienteId;

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  Future<void> _generar() async {
    final repositorio = context.read<CuentaRepository>();
    final sesion = context.read<SessionController>();
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final registro = await repositorio.registrarSegundoFactor();
      if (!mounted) {
        return;
      }
      setState(() {
        _registro = registro;
        _paso = 1;
      });
    } on ApiException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        if (e.clave == '2FA_YA_ACTIVO') {
          _yaActivo = true;
        } else {
          _error = e;
        }
      });
      if (e.clave == '2FA_YA_ACTIVO') {
        await sesion.marcarSegundoFactorActivo();
      }
    } finally {
      if (mounted) {
        setState(() => _cargando = false);
      }
    }
  }

  Future<void> _activar() async {
    if (!_formulario.currentState!.validate()) {
      return;
    }
    await _enviarCodigo(_codigo.text.trim());
  }

  Future<void> _enviarCodigo(String codigo) async {
    final biometria = context.read<AutorizacionBiometrica>();
    final repositorio = context.read<CuentaRepository>();
    final sesion = context.read<SessionController>();
    final clienteId = _clienteId;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final registro = _registro;
      if (registro == null) {
        throw StateError('No hay un registro TOTP pendiente');
      }
      await biometria.guardarSecreto(clienteId, registro.secreto);
      try {
        await repositorio.activarSegundoFactor(codigo);
      } on ApiException {
        await biometria.eliminarSecreto(clienteId);
        rethrow;
      }
      await sesion.marcarSegundoFactorActivo();
      if (mounted) {
        setState(() => _activado = true);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _error = e);
      }
    } on PlatformException catch (e) {
      if (mounted) {
        setState(
          () => _error = ApiException(
            mensaje: e.message ?? 'No se pudo guardar la clave TOTP.',
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _cargando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Código de seguridad')),
      body: SafeArea(
        child: ContenidoCentrado(anchoMaximo: 620, child: _contenido()),
      ),
    );
  }

  Widget _contenido() {
    if (_activado || _yaActivo) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          VistaMensaje(
            icono: Icons.verified_user,
            titulo: _activado
                ? '¡Listo! Tu código de seguridad está activo'
                : 'Ya tienes activo tu código de seguridad',
            mensaje:
                'Para pagar, usa el código de tu app autenticadora. Puedes activar la huella desde Mi cuenta '
                'después de verificar un código.',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => context.go(Rutas.catalogo),
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Continuar'),
          ),
        ],
      );
    }
    final registro = _registro;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Text(
            'Antes de continuar, activa el código de seguridad para autorizar pagos. Escanea el QR con '
            'Google Authenticator u otra app compatible.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
        Expanded(
          child: Stepper(
            type: StepperType.horizontal,
            currentStep: _paso,
            onStepTapped: (paso) {
              if (registro != null && paso > 0) {
                setState(() => _paso = paso);
              }
            },
            controlsBuilder: (context, detalles) =>
                _controles(detalles.stepIndex),
            steps: [
              Step(
                title: Text(_paso == 0 ? 'Genera' : ''),
                isActive: true,
                state: registro == null
                    ? StepState.editing
                    : StepState.complete,
                content: const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Se crea una clave única para tu cuenta. Solo se muestra una vez.',
                  ),
                ),
              ),
              Step(
                title: Text(_paso == 1 ? 'Agrega' : ''),
                isActive: registro != null,
                state: _paso > 1 ? StepState.complete : StepState.indexed,
                content: registro == null
                    ? const SizedBox.shrink()
                    : _clave(registro),
              ),
              Step(
                title: Text(_paso == 2 ? 'Confirma' : ''),
                isActive: _paso == 2,
                content: Form(
                  autovalidateMode: AutovalidateMode.onUnfocus,
                  key: _formulario,
                  child: TextFormField(
                    controller: _codigo,
                    decoration: const InputDecoration(
                      labelText: 'Código de 6 dígitos',
                      helperText: 'El que muestra tu app en este momento',
                      counterText: '',
                    ),
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    autofillHints: const [AutofillHints.oneTimeCode],
                    validator: Validadores.codigo2fa,
                    onFieldSubmitted: (_) => _activar(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _controles(int paso) {
    final colores = Theme.of(context).colorScheme;
    final List<Widget> botones = switch (paso) {
      0 => [
        BotonConCarga(
          texto: 'Generar código QR',
          icono: Icons.qr_code,
          cargando: _cargando,
          alPresionar: _generar,
        ),
      ],
      1 => [
        FilledButton.icon(
          onPressed: _cargando ? null : () => setState(() => _paso = 2),
          icon: const Icon(Icons.arrow_forward),
          label: const Text('Ya la agregué a mi app'),
        ),
      ],
      _ => [
        BotonConCarga(
          texto: 'Activar',
          icono: Icons.check,
          cargando: _cargando,
          alPresionar: _activar,
        ),
        TextButton(
          onPressed: _cargando ? null : () => setState(() => _paso = 1),
          child: const Text('Ver el código QR'),
        ),
      ],
    };
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: botones,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!.mensajeCompleto,
              style: TextStyle(color: colores.error),
            ),
          ],
        ],
      ),
    );
  }

  Widget _clave(RegistroSegundoFactor registro) {
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Escanea este código con tu app autenticadora:'),
        const SizedBox(height: 12),
        Center(
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.all(12),
            child: QrImageView(
              data: registro.uriOtpauth,
              size: 200,
              semanticsLabel: 'Código QR para tu app autenticadora',
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '¿No puedes escanear? Escribe esta clave:',
          style: tema.textTheme.bodyMedium,
        ),
        Row(
          children: [
            Expanded(
              child: SelectableText(
                registro.secreto,
                style: tema.textTheme.titleMedium,
              ),
            ),
            IconButton(
              tooltip: 'Copiar clave',
              icon: const Icon(Icons.copy),
              onPressed: () =>
                  Clipboard.setData(ClipboardData(text: registro.secreto)),
            ),
          ],
        ),
        Text(
          'Guárdala en un lugar seguro: no se volverá a mostrar.',
          style: tema.textTheme.bodySmall?.copyWith(
            color: tema.colorScheme.error,
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/router.dart';
import '../../core/api/api_exception.dart';
import '../../core/session/session_controller.dart';
import '../../core/validation/validadores.dart';
import '../../shared/widgets/estados.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.correoInicial});

  final String? correoInicial;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formulario = GlobalKey<FormState>();
  late final _correo = TextEditingController(text: widget.correoInicial);
  final _contrasena = TextEditingController();
  bool _ocultar = true;
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_formulario.currentState!.validate()) {
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await context.read<SessionController>().iniciarSesion(
        correo: _correo.text,
        contrasena: _contrasena.text,
      );
    } on ApiException catch (e) {
      setState(() => _error = e.mensajeCompleto);
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final aviso = context.watch<SessionController>().aviso;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, restricciones) {
            final escritorio = restricciones.maxWidth >= 900;
            final relleno = escritorio ? 32.0 : 24.0;
            return SingleChildScrollView(
              padding: EdgeInsets.all(relleno),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: restricciones.maxHeight > relleno * 2
                      ? restricciones.maxHeight - relleno * 2
                      : 0,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: escritorio ? 1040 : 420,
                    ),
                    child: escritorio
                        ? Row(
                            children: [
                              Expanded(child: _panelPresentacion(tema)),
                              const SizedBox(width: 24),
                              Expanded(
                                child: Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(32),
                                    child: _construirFormulario(
                                      context,
                                      aviso,
                                      tema,
                                      mostrarMarca: false,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : _construirFormulario(
                            context,
                            aviso,
                            tema,
                            mostrarMarca: true,
                          ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _construirFormulario(
    BuildContext context,
    String? aviso,
    ThemeData tema, {
    required bool mostrarMarca,
  }) {
    return AutofillGroup(
      child: Form(
        autovalidateMode: AutovalidateMode.onUnfocus,
        key: _formulario,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (mostrarMarca) ...[
              Icon(
                Icons.account_balance_wallet_rounded,
                size: 56,
                color: tema.colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(
                'GestoPago',
                textAlign: TextAlign.center,
                style: tema.textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Paga tus servicios y recargas',
                textAlign: TextAlign.center,
                style: tema.textTheme.bodyLarge?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 32),
            ] else ...[
              Text('Inicia sesión', style: tema.textTheme.headlineSmall),
              const SizedBox(height: 6),
              Text(
                'Accede a tu cuenta para continuar.',
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
            ],
            if (aviso != null) ...[
              _Aviso(texto: aviso, icono: Icons.info_outline),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _correo,
              decoration: const InputDecoration(
                labelText: 'Correo electrónico',
                prefixIcon: Icon(Icons.mail_outline),
              ),
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [
                AutofillHints.email,
                AutofillHints.username,
              ],
              textInputAction: TextInputAction.next,
              validator: Validadores.correo,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _contrasena,
              decoration: InputDecoration(
                labelText: 'Contraseña',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: _ocultar
                      ? 'Mostrar contraseña'
                      : 'Ocultar contraseña',
                  icon: Icon(
                    _ocultar ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () => setState(() => _ocultar = !_ocultar),
                ),
              ),
              obscureText: _ocultar,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _entrar(),
              validator: Validadores.contrasenaLogin,
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              _Aviso(
                texto: _error!,
                icono: Icons.error_outline,
                esError: true,
              ),
            ],
            const SizedBox(height: 24),
            BotonConCarga(
              texto: 'Iniciar sesión',
              cargando: _enviando,
              alPresionar: _entrar,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _enviando ? null : () => context.push(Rutas.registro),
              child: const Text('¿No tienes cuenta? Regístrate'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _panelPresentacion(ThemeData tema) {
    return Container(
      padding: const EdgeInsets.all(36),
      decoration: BoxDecoration(
        color: tema.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.account_balance_wallet_rounded,
            size: 42,
            color: tema.colorScheme.onPrimaryContainer,
          ),
          const SizedBox(height: 24),
          Text(
            'GestoPago',
            style: tema.textTheme.titleLarge?.copyWith(
              color: tema.colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 40),
          Text(
            'Tus pagos, con claridad y control.',
            style: tema.textTheme.headlineMedium?.copyWith(
              color: tema.colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Consulta el saldo antes de pagar, revisa cada cargo y conserva tu comprobante.',
            style: tema.textTheme.bodyLarge?.copyWith(
              color: tema.colorScheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({
    required this.texto,
    required this.icono,
    this.esError = false,
  });

  final String texto;
  final IconData icono;
  final bool esError;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final fondo = esError ? colores.errorContainer : colores.secondaryContainer;
    final texto = esError
        ? colores.onErrorContainer
        : colores.onSecondaryContainer;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, color: texto),
          const SizedBox(width: 12),
          Expanded(
            child: Text(this.texto, style: TextStyle(color: texto)),
          ),
        ],
      ),
    );
  }
}
